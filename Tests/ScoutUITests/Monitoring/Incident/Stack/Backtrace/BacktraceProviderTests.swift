//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import Foundation
import Scout
import Testing

@testable import ScoutUI

@MainActor
@Suite("BacktraceProvider")
struct BacktraceProviderTests {
    let incidentID = UUID()

    @Test("Reads the backtrace record named after the incident")
    func readsBacktrace() async throws {
        var record = Record(recordType: "Backtrace", recordID: UUID(incidentBacktrace: incidentID).uuidString)
        record["backtrace"] = try JSONEncoder().encode(Backtrace.sample)
        let database = NamedRecordDatabase(record: record)

        let detail = try await BacktraceProvider(incidentID: incidentID.uuidString).fetch(in: database)

        #expect(detail == BacktraceDetail(backtrace: .sample, tables: [:]))
    }

    @Test("Hang details read the backtrace and its symbol table once")
    func hangSymbols() async throws {
        let hang = Hang.stub()
        let stub = BacktraceStub()
        let database = try NamedRecordDatabase(record: stub.makeBacktrace(incident: hang.id))
        try database.records.add(stub.makeSymbols())

        let detail = try await BacktraceProvider(incidentID: hang.id).fetch(in: database)
        #expect(detail?.groupKey == "MyApp|main")
        #expect(await database.lookupCount == 1)
        #expect(database.records.readCount(of: BundledSymbols.fileType) == 1)
    }

    @Test("An incident without a backtrace record gives none")
    func missingRecord() async throws {
        let backtrace = try await BacktraceProvider(incidentID: incidentID.uuidString).fetch(in: DatabaseStub())

        #expect(backtrace == nil)
    }

    @Test("An incident id that is not a UUID gives none")
    func malformedID() async throws {
        let backtrace = try await BacktraceProvider(incidentID: "c-1").fetch(in: DatabaseStub())

        #expect(backtrace == nil)
    }
}

private actor NamedRecordDatabase: RecordReader {
    let records = DatabaseStub()
    private let record: Record
    private(set) var lookupCount = 0

    init(record: Record) {
        self.record = record
    }

    func read(matching query: RecordQuery, fields: [String]?, limit: Int) async throws -> RecordChunk {
        try await records.read(matching: query, fields: fields, limit: limit)
    }

    func lookup(recordName: String, fields: [String]?) async throws -> Record {
        lookupCount += 1
        guard recordName == record.recordID else {
            throw RecordNotFoundError()
        }
        return record
    }
}
