//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import ConnectorSupport
import Foundation
import Testing

@testable import Scout
@testable import ScoutUI

@Suite("IncidentBacktraces")
struct IncidentBacktracesTests {
    let stub = BacktraceStub()

    @Test("Backtraces of the given incidents load with their tables and give group keys by incident")
    func loading() async throws {
        let incident = UUID().uuidString
        let other = UUID().uuidString
        let database = try IncidentDatabase(backtraces: [stub.makeBacktrace(incident: incident), stub.makeBacktrace(incident: other)], symbols: [stub.makeSymbols()])

        let loaded = try await IncidentBacktraces(incidentIDs: [incident], database: database)

        #expect(loaded.details[incident]?.backtrace == stub.backtrace)
        #expect(loaded.groupKeys == [incident: "MyApp|main"])
    }

    @Test("More incidents than one membership filter holds load in several batches")
    func batches() async throws {
        let incidents = (0..<300).map { _ in UUID().uuidString }
        let database = try IncidentDatabase(backtraces: incidents.map(stub.makeBacktrace), symbols: [stub.makeSymbols()])

        let loaded = try await IncidentBacktraces(incidentIDs: incidents, database: database)

        #expect(Set(loaded.details.keys) == Set(incidents))
    }

    @Test("A backtrace that does not decode is skipped, and the others still load")
    func undecodable() async throws {
        let incident = UUID().uuidString
        let corrupted = UUID().uuidString
        let missing = UUID().uuidString
        var record = try stub.makeBacktrace(incident: corrupted)
        record["backtrace"] = Data("corrupted".utf8)
        let database = try IncidentDatabase(backtraces: [stub.makeBacktrace(incident: incident), record], symbols: [stub.makeSymbols()])

        let loaded = try await IncidentBacktraces(incidentIDs: [incident, corrupted, missing], database: database)

        #expect(loaded.groupKeys == [incident: "MyApp|main"])
        #expect(loaded.found == [incident, corrupted])
    }

    @Test("An incident id that is not a UUID loads nothing")
    func malformedID() async throws {
        let database = IncidentDatabase(backtraces: [], symbols: [])

        let loaded = try await IncidentBacktraces(incidentIDs: ["c-1"], database: database)

        #expect(loaded.details.isEmpty)
    }
}

private struct IncidentDatabase: RecordReader {
    let backtraces: [Record]
    let symbols: [Record]

    func read(matching query: RecordQuery, fields: [String]?, limit: Int) async throws -> RecordChunk {
        for filter in query.filters {
            guard case .strings(let values) = filter.value, values.count <= 250 else {
                throw MembershipLimitError()
            }
        }
        return RecordChunk(records: (backtraces + symbols).matching(query), cursor: nil)
    }

    func lookup(recordName: String, fields: [String]?) async throws -> Record {
        throw RecordNotFoundError()
    }
}

private struct MembershipLimitError: Error {}
