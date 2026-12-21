//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

package protocol DatabaseWriter: Sendable {
    func write(record: Record) async throws
    func write(records: [Record]) async throws
}

extension DatabaseWriter {
    package func write(record: Record) async throws {
        try await write(records: [record])
    }
}
