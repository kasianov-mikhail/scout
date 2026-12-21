//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

package protocol RecordReader: Sendable {
    var backendID: String? { get }
    var allowsSessionEventScan: Bool { get }

    func read(matching query: RecordQuery, fields: [String]?, limit: Int) async throws -> RecordChunk
    func lookup(recordName: String, fields: [String]?) async throws -> Record
}

extension RecordReader {
    package var backendID: String? { nil }

    package var allowsSessionEventScan: Bool {
        true
    }

    package func read(matching query: RecordQuery, fields: [String]?) async throws -> RecordChunk {
        try await read(matching: query, fields: fields, limit: defaultRecordPageSize)
    }
}
