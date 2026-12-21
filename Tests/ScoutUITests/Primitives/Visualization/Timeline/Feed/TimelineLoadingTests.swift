//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import Testing

@testable import ScoutUI

@MainActor
struct TimelineLoadingTests {
    private let deviceID = UUID()
    private let installID = UUID()
    private let launchID = UUID()
    private let database = DatabaseStub()
    private let provider = TimelineProvider()

    private func seed(sessions: Int, events: Int) -> [UUID] {
        database.add(
            .deviceStub(deviceID: deviceID, date: TimelineFixture.baseDate),
            .installStub(installID: installID, deviceID: deviceID, date: TimelineFixture.baseDate),
            .launchStub(launchID: launchID, installID: installID, deviceID: deviceID, startDate: TimelineFixture.baseDate)
        )

        return (0..<sessions).map { index in
            let id = UUID()
            let start = TimelineFixture.at(Double(index * 100))
            database.add(.sessionStub(sessionID: id, launchID: launchID, installID: installID, startDate: start))

            for offset in 0..<events {
                let name = "event-\(index)-\(offset)"
                database.add(.eventStub(name: name, sessionID: id, date: start.addingTimeInterval(Double(offset))))
            }
            return id
        }
    }

    private func start(focus: TimelineFocus? = nil) async throws -> CountingReader {
        let reader = CountingReader(database: database)
        let feed = TimelineFeed(deviceID: deviceID, database: reader)
        let anchor = focus.map { TimelineAnchor(date: $0.date, installID: $0.installID) }

        await provider.start(feed: feed, anchor: anchor, focus: focus)
        _ = try #require(provider.result).get()
        return reader
    }

    @Test("Sessions without events are useful before the end of the history")
    func sparse() async throws {
        let ids = seed(sessions: 730, events: 0)
        let reader = try await start()

        #expect(await reader.reads == 9)
        #expect(provider.entries.filter { $0.kind == .loop }.map(\.id) == ids.prefix(12).map { "loop-\($0)" })
        #expect(!provider.newer.pendingInstalls.isEmpty)
    }

    @Test("Dense sessions fit one event read and resume without losing the rest of the session page")
    func dense() async throws {
        _ = seed(sessions: 25, events: 30)
        let reader = try await start()
        #expect(await reader.reads == 9)
        #expect(provider.entries.count { $0.kind == .event } == 360)
        #expect(provider.exportText?.contains("360 events") == true)

        try await finish(provider.newer, in: reader)
        #expect(await reader.reads == 10)
        #expect(provider.exportText?.contains("750 events") == true)
        let expected = (0..<25).flatMap { index in (0..<30).map { "event-\(index)-\($0)" } }
        #expect(provider.entries.filter { $0.kind == .event }.map(\.title.text) == expected)
    }

    @Test("Both sides page outwards from a focused event or incident", arguments: [false, true])
    func anchored(incident: Bool) async throws {
        let ids = seed(sessions: 61, events: incident ? 1 : 30)
        let focus: TimelineFocus
        if incident {
            var crash = Record.crashStub(deviceID: deviceID, date: TimelineFixture.at(3001))
            crash["session_id"] = ids[30].uuidString
            database.add(crash)
            focus = TimelineFocus(crash: try Crash(record: crash))
        } else {
            let event = Event.stub(sessionID: ids[30], installID: installID, date: TimelineFixture.at(3000))
            database.add(event.record)
            focus = TimelineFocus(event: event)
        }

        let reader = try await start(focus: focus)
        #expect(await reader.reads == 11)
        let focused = try #require(provider.entries.first { $0.id == focus.id })
        #expect(focused.tint != nil)
        #expect(focused.chip == focus.chip)
        #expect(!provider.older.pendingInstalls.isEmpty)
        #expect(!provider.newer.pendingInstalls.isEmpty)

        try await finish(provider.newer, in: reader)
        try await finish(provider.older, in: reader)
        #expect(provider.entries.filter { $0.kind == .fork }.map(\.id) == ids.map { "fork-\($0)" })
        #expect(provider.entries.count { $0.id == focus.id } == 1)
        #expect(provider.exportText?.contains("61 sessions") == true)
    }

    @Test("An empty launch needs no event query")
    func emptyLaunch() async throws {
        _ = seed(sessions: 0, events: 0)
        let reader = try await start()

        #expect(await reader.reads == 8)
        #expect(provider.newer.pendingInstalls.isEmpty)
        #expect(provider.entries.first { $0.kind == .launch }?.subtitle?.text == "No sessions")
    }

    @Test("An individual session keeps every page of events")
    func largeSession() async throws {
        _ = seed(sessions: 1, events: 401)
        let reader = try await start()

        #expect(await reader.reads == 10)
        #expect(provider.entries.count { $0.kind == .event } == 401)
        #expect(provider.newer.pendingInstalls.isEmpty)
    }

    @Test("An overlapping session stays focused even beyond the closest page", arguments: [16, 40])
    func overlapping(distance: Int) async throws {
        let ids = seed(sessions: 80, events: 0)
        let event = Event.stub(sessionID: ids[20], installID: installID, date: TimelineFixture.at(Double((20 + distance) * 100)))
        database.add(event.record)

        let reader = try await start(focus: TimelineFocus(event: event))
        #expect(provider.entries.contains { $0.id == event.id && $0.tint != nil })
        #expect(await reader.reads <= 16)

        try await finish(provider.older, in: reader)
        try await finish(provider.newer, in: reader)
        let rail = try #require(provider.result).get()
        let sessions = rail.installs.flatMap(\.launches).flatMap(\.sessions)
        #expect(sessions.map(\.session.sessionID) == ids)
        #expect(sessions.flatMap(\.events).map(\.id) == [event.id])
    }

    @Test("A late response from a previous start leaves the current page and cursor intact")
    func restart() async throws {
        let ids = seed(sessions: 25, events: 0)
        let previous = DatabaseStub()
        previous.add(.installStub(installID: installID, deviceID: deviceID, date: TimelineFixture.baseDate))
        let started = Gate()
        let blocked = Gate()
        previous.gate = blocked

        let feed = TimelineFeed(deviceID: deviceID, database: previous)
        let first = Task {
            started.open()
            await provider.start(feed: feed, anchor: nil, focus: nil)
        }

        await started.wait()
        defer { blocked.open() }
        let reader = try await start()
        blocked.open()
        await first.value

        #expect(previous.readCount(of: "Session") == 0)
        #expect(provider.entries.count { $0.kind == .loop } == 12)
        try await finish(provider.newer, in: reader)
        #expect(provider.entries.filter { $0.kind == .loop }.map(\.id) == ids.map { "loop-\($0)" })
    }

    @Test("A cancelled start never publishes or requests sessions after the initial reads")
    func cancellation() async {
        _ = seed(sessions: 25, events: 0)
        let gate = Gate()
        database.gate = gate
        let feed = TimelineFeed(deviceID: deviceID, database: database)
        let load = Task { await provider.start(feed: feed, anchor: nil, focus: nil) }

        await Task.yield()
        load.cancel()
        gate.open()
        await load.value

        #expect(provider.result == nil)
        #expect(provider.entries.isEmpty)
        #expect(provider.exportText == nil)
        #expect(database.readCount(of: "Session") == 0)
    }

    private func finish(_ lane: RailLane, in reader: CountingReader) async throws {
        while !lane.pendingInstalls.isEmpty {
            let page = try await lane.loadMore(in: reader)
            let rail = try #require(provider.result).get()
            provider.result = .success(rail.merged(sessions: page.sessions, events: page.events))
        }
    }
}

private actor CountingReader: RecordReader {
    private let database: DatabaseStub
    private(set) var reads = 0

    init(database: DatabaseStub) {
        self.database = database
    }

    func lookup(recordName: String, fields: [String]?) async throws -> Record {
        reads += 1
        return try await database.lookup(recordName: recordName, fields: fields)
    }

    func read(matching query: RecordQuery, fields: [String]?, limit: Int) async throws -> RecordChunk {
        reads += 1
        return wrap(try await database.read(matching: query, fields: fields, limit: limit))
    }

    private func wrap(_ page: RecordChunk) -> RecordChunk {
        let cursor = page.cursor.map { cursor in
            RecordCursor {
                try await self.next(cursor)
            }
        }
        return RecordChunk(records: page.records, cursor: cursor)
    }

    private func next(_ cursor: RecordCursor) async throws -> RecordChunk {
        reads += 1
        return wrap(try await cursor.next())
    }
}
