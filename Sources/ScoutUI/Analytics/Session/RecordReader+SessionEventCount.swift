//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

extension RecordReader {
    func sessionEventCount(_ sessionID: UUID) async throws -> Int {
        let filter = RecordQuery.Filter(field: "session_id", op: .equals, value: .string(sessionID.uuidString))
        let query = RecordQuery(recordType: Event.self, filters: [filter])
        let fields = ["date"]

        try Task.checkCancellation()
        var page = try await read(matching: query, fields: fields)
        var total = page.records.count

        while let cursor = page.cursor {
            try Task.checkCancellation()
            page = try await cursor.next(fields)
            total += page.records.count
        }

        try Task.checkCancellation()
        return total
    }
}
