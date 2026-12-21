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
struct SessionEventCountTests {
    @Test(arguments: [0, 1, 30, 400, 1_201], [nil, 801] as [Int?])
    func registeredCount(total: Int, snapshot: Int?) async throws {
        let database = SessionDatabase(total: 801, closed: true, storedCount: total)
        let event = EventContextProvider(sessionID: database.id, deviceID: nil, eventCount: snapshot)
        let incident = IncidentContextProvider(sessionID: database.id, deviceID: nil, eventCount: snapshot)

        #expect(try await event.fetch(in: database).eventCount == total)
        #expect(try await incident.fetch(in: database).eventCount == total)
        #expect(await database.pages == 0)
        #expect(await database.lookups == 2)
        #expect(event.partial == nil)
        #expect(incident.partial == nil)
    }

    @Test(arguments: [0, 1, 30, 400, 1_201], [false, true])
    func directLookup(total: Int, closed: Bool) async throws {
        let database = SessionDatabase(total: total, closed: closed)
        let event = EventContextProvider(sessionID: database.id, deviceID: nil)
        let incident = IncidentContextProvider(sessionID: database.id, deviceID: nil)

        let first = try await event.fetch(in: database)
        #expect(first.eventCount == total)
        #expect(first.sessionSummary.hasSuffix(total == 1 ? "1 event" : "\(total) events"))
        #expect(await database.pages == total / 400 + 1)

        let second = try await incident.fetch(in: database)
        #expect(second.eventCount == total)
        #expect(await database.pages == 2 * (total / 400 + 1))
        #expect(await database.lookups == 2)
    }

    @Test(arguments: [0, 801])
    func inspector(total: Int) async throws {
        let database = SessionDatabase(total: total, closed: true)
        let timeline = try await SessionTimelineProvider(sessionID: database.id, deviceID: nil).fetch(in: database)
        let count = try #require(timeline.closedSessionEventCount)
        #expect(count == total)
        #expect(await database.pages == total / 400 + 1)

        let event = EventContextProvider(sessionID: database.id, deviceID: nil, eventCount: count)
        let incident = IncidentContextProvider(Crash.stub(sessionID: database.id), eventCount: count)
        #expect(try await event.fetch(in: database).eventCount == total)
        #expect(try await incident.fetch(in: database).eventCount == total)
        #expect(await database.pages == total / 400 + 1)
    }

    @Test(arguments: [nil, 12] as [Int?])
    func openSessionRecountsLateEvents(storedCount: Int?) async throws {
        let database = SessionDatabase(total: 30, storedCount: storedCount)
        let timeline = try await SessionTimelineProvider(sessionID: database.id, deviceID: nil).fetch(in: database)
        #expect(timeline.closedSessionEventCount == nil)

        await database.appendEvent()
        let event = EventContextProvider(sessionID: database.id, deviceID: nil, eventCount: timeline.closedSessionEventCount)
        #expect(try await event.fetch(in: database).eventCount == 31)

        await database.appendEvent()
        let incident = IncidentContextProvider(Hang.stub(sessionID: database.id), eventCount: timeline.closedSessionEventCount)
        #expect(try await incident.fetch(in: database).eventCount == 32)
        #expect(await database.pages == 3)
    }

    @Test(arguments: [false, true], [nil, 12] as [Int?])
    func contextWithoutScanning(closed: Bool, snapshot: Int?) async throws {
        let database = SessionDatabase(total: 1_201, allowsSessionEventScan: false, closed: closed)
        let event = EventContextProvider(sessionID: database.id, deviceID: nil, eventCount: snapshot)
        let incident = IncidentContextProvider(sessionID: database.id, deviceID: nil, eventCount: snapshot)
        let expected = closed ? snapshot : nil

        #expect(try await event.fetch(in: database).eventCount == expected)
        #expect(try await incident.fetch(in: database).eventCount == expected)
        #expect(await database.pages == 0)
    }

    @Test func failedContinuation() async throws {
        let database = SessionDatabase(total: 801, failContinuation: true)
        let event = EventContextProvider(sessionID: database.id, deviceID: nil)
        let incident = IncidentContextProvider(sessionID: database.id, deviceID: nil)

        await #expect(throws: ReadFailure.self) {
            try await event.fetch(in: database)
        }
        #expect(event.partial?.info.startDate != nil)
        #expect(event.partial?.eventCount == nil)
        #expect(!event.isLoading)

        let context = try await incident.fetch(in: database)
        #expect(context.sessionStart != nil)
        #expect(context.eventCount == nil)
        #expect(await database.pages == 4)
    }

    @Test func cancellationLeavesContextAvailable() async throws {
        let gate = Gate()
        let database = SessionDatabase(total: 1_201, gate: gate)
        let incident = IncidentContextProvider(sessionID: database.id, deviceID: nil)
        let task = Task { try await incident.fetch(in: database) }

        await database.continuationStarted.wait()
        #expect(incident.partial?.sessionStart != nil)
        #expect(incident.partial?.eventCount == nil)
        #expect(incident.result == nil)

        task.cancel()
        gate.open()
        await #expect(throws: CancellationError.self) {
            try await task.value
        }
        #expect(await database.pages == 2)
        #expect(try await incident.fetch(in: database).eventCount == 1_201)
    }
}

private struct ReadFailure: Error {}

private actor SessionDatabase: RecordReader {
    let allowsSessionEventScan: Bool
    let id = UUID()
    let continuationStarted = Gate()
    private let closed: Bool
    private let storedCount: Int?
    private let failContinuation: Bool
    private let gate: Gate?
    private var total: Int
    private(set) var pages = 0
    private(set) var lookups = 0

    init(total: Int, allowsSessionEventScan: Bool = true, closed: Bool = false, storedCount: Int? = nil, failContinuation: Bool = false, gate: Gate? = nil) {
        self.allowsSessionEventScan = allowsSessionEventScan
        self.total = total
        self.closed = closed
        self.storedCount = storedCount
        self.failContinuation = failContinuation
        self.gate = gate
    }

    func appendEvent() {
        total += 1
    }

    func lookup(recordName: String, fields: [String]?) async throws -> Record {
        #expect(recordName == id.uuidString)
        lookups += 1
        let start = Date(timeIntervalSince1970: 1_760_000_000)
        var record = Session.stub(sessionID: id, startDate: start, endDate: closed ? start.addingTimeInterval(60) : nil).record
        if fields?.contains("event_count") == true {
            record["event_count"] = storedCount
        }
        return record
    }

    func read(matching query: RecordQuery, fields: [String]?, limit: Int) async throws -> RecordChunk {
        guard query.recordType == Event.recordType else {
            return RecordChunk(records: [], cursor: nil)
        }
        #expect(query.filters == [.init(field: "session_id", op: .equals, value: .string(id.uuidString))])
        #expect(limit == 400)
        #expect(fields == (query.sort.isEmpty ? ["date"] : Event.desiredKeys))
        return try await page(offset: 0, limit: limit)
    }

    private func page(offset: Int, limit: Int) async throws -> RecordChunk {
        pages += 1
        if offset > 0 {
            continuationStarted.open()
            await gate?.wait()
            if failContinuation {
                throw ReadFailure()
            }
        }

        let end = min(offset + limit, total)
        let records = (offset..<end).map { index in
            Event.stub(sessionID: id, date: index == 0 ? nil : Date(timeIntervalSince1970: Double(total - index))).record
        }

        let cursor =
            records.count == limit
            ? RecordCursor {
                try await self.page(offset: end, limit: limit)
            } : nil
        return RecordChunk(records: records, cursor: cursor)
    }
}
