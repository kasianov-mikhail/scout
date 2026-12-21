//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Testing

@testable import Scout
@testable import ScoutUI

@MainActor
@Suite("Incident tiles provider")
struct IncidentTilesProviderTests {
    @Test("Hang tiles show peak duration without reading backtraces or symbols")
    func hangSymbols() async throws {
        let database = DatabaseStub()
        let peak = Hang.stub(name: "Layout", duration: 9)
        database.add(peak.record, Hang.stub(name: "Layout", duration: 2).record, Hang.stub(name: "Save").record)
        let stub = BacktraceStub()
        try database.add(stub.makeBacktrace(incident: peak.id), stub.makeSymbols())
        let provider = IncidentTilesProvider<Hang>()

        for _ in 0..<2 {
            let tiles = try await provider.fetch(in: database)
            #expect(tiles.map(\.name) == ["Layout", "Save"])
            #expect(tiles.map(\.count) == [2, 1])
            #expect(tiles.first?.subtitle == "Severe · up to 9.0 s")
            #expect(database.readCount(of: BacktraceRecord.recordType) == 0)
            #expect(database.readCount(of: BundledSymbols.fileType) == 0)
        }
    }

    @Test("Hang tiles skip backtraces for both an empty feed and a full page with a cursor", arguments: [0, defaultRecordPageSize + 1])
    func hangPages(count: Int) async throws {
        let database = DatabaseStub()
        for _ in 0..<count {
            database.add(Hang.stub().record)
        }

        let tiles = try await IncidentTilesProvider<Hang>().fetch(in: database)
        #expect(tiles.map(\.count) == (count == 0 ? [] : [defaultRecordPageSize]))
        #expect(tiles.first?.tally.isPartial == (count == 0 ? nil : true))
        #expect(database.readCount(of: Hang.recordType) == 1)
        #expect(database.readCount(of: BacktraceRecord.recordType) == 0)
        #expect(database.readCount(of: BundledSymbols.fileType) == 0)
    }

    @Test("Crash and resource tiles show the symbol from the backtrace")
    func symbolSubtitles() async throws {
        func check<Element: RecordDecodable & Incident>(_ incident: Element) async throws {
            let database = DatabaseStub()
            let stub = BacktraceStub()
            try database.add(incident.record, stub.makeBacktrace(incident: incident.id), stub.makeSymbols())

            let tiles = try await IncidentTilesProvider<Element>().fetch(in: database)
            #expect(tiles.map(\.subtitle) == ["main"])
            #expect(database.readCount(of: BacktraceRecord.recordType) == 1)
            #expect(database.readCount(of: BundledSymbols.fileType) == 1)
        }

        try await check(Crash.stub())
        try await check(ResourceException.sample)
    }

    @Test("The list falls back to the loaded page when the index is missing")
    func missingIndex() async throws {
        let database = DatabaseStub()
        database.add(Crash.stub(name: "NSRangeException", date: Date()).record)

        let provider = IncidentTilesProvider<Crash>()
        await provider.fetchAgain(in: database)

        let result = try #require(provider.result)
        let tiles = try result.get()

        #expect(tiles.map(\.name) == ["NSRangeException"])
        #expect(tiles.map(\.count) == [1])
        #expect(database.readCount(of: Crash.recordType) == 1)
    }

    @Test("Switching to a narrower range drops the records of the wider one")
    func narrowerRange() async throws {
        let database = DatabaseStub()
        let now = Date()
        database.add(Crash.stub(name: "Old", date: now.addingTimeInterval(-90 * 86_400)).record)
        database.add(Crash.stub(name: "Recent", date: now).record)

        let provider = IncidentTilesProvider<Crash>(range: .year)
        await provider.fetchAgain(in: database)

        provider.range = .week
        #expect(provider.isLoading)
        await provider.fetchAgain(in: database)

        let result = try #require(provider.result)
        let tiles = try result.get()

        #expect(tiles.map(\.name) == ["Recent"])
        #expect(tiles.map(\.count) == [1])
    }

    @Test("Unkeyed incidents are read raw and counted")
    func unkeyedRecords() async throws {
        let database = DatabaseStub()
        let now = Date()
        let keyed = Crash.stub(name: "Keyed", fingerprint: "A", date: now)
        let unkeyed = Crash.stub(name: "Unkeyed", fingerprint: "B", date: now.addingTimeInterval(-2 * 3600))
        database.add(keyed.record, unkeyed.record)
        database.add(
            index: IncidentIndex(
                tallies: [IncidentTally(fingerprint: "A", name: "Keyed", count: 1, firstHour: now.startOfHour)],
                unkeyed: now.addingTimeInterval(-3 * 3600)..<now.addingTimeInterval(-3600)
            ),
            for: Crash.recordType
        )

        let provider = IncidentTilesProvider<Crash>()
        await provider.fetchAgain(in: database)

        let result = try #require(provider.result)
        let tiles = try result.get()

        #expect(tiles.map(\.name) == ["Keyed", "Unkeyed"])
        #expect(tiles.map(\.count) == [1, 1])
        #expect(database.readCount(of: Crash.recordType) == 2)
    }

    @Test("Partial indexes retain feed groups without recounting or comparing them")
    func partialIndex() async throws {
        let database = DatabaseStub()
        database.add(Crash.stub(name: "Older", fingerprint: "B", date: Date()).record)
        let tally = IncidentTally(fingerprint: "A", name: "Keyed", count: 8, firstHour: Date().startOfHour)
        database.add(index: IncidentIndex(tallies: [tally], unkeyed: nil, isPartial: true), for: Crash.recordType)

        let tiles = try await IncidentTilesProvider<Crash>().fetch(in: database)
        #expect(tiles.map(\.count) == [8, 1])
        #expect(tiles.allSatisfy { $0.changeLabel == nil })
        #expect(database.readCount(of: Crash.recordType) == 1)
    }
}
