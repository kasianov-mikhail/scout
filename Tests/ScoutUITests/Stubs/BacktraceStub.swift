//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import Foundation
import SymbolTable
import Testing

@testable import Scout
@testable import ScoutUI

struct BacktraceStub {
    private let app = UUID()

    var backtrace: Backtrace {
        Backtrace(
            images: [Backtrace.Image(name: "MyApp", uuid: app)],
            threads: [Backtrace.Thread(attributed: true, frames: [Backtrace.Frame(image: 0, offset: 0x10)])]
        )
    }

    func makeBacktrace(incident: String) throws -> Record {
        let id = UUID(incidentBacktrace: try #require(UUID(uuidString: incident))).uuidString
        var record = Record(recordType: BacktraceRecord.recordType, recordID: id)
        record["uuid"] = id
        record["incident_id"] = incident
        record["backtrace"] = try JSONEncoder().encode(backtrace)
        return record
    }

    func makeSymbols() throws -> Record {
        let table = SymbolTable(
            uuid: app,
            functions: [SymbolTable.Function(start: 0, end: 0x100, name: "main")],
            lines: [],
            inlines: []
        )

        var record = Record(recordType: BundledSymbols.fileType, recordID: UUID(symbolsFile: app).uuidString)
        record["uuid"] = record.recordID
        record["file"] = try table.data
        return record
    }
}
