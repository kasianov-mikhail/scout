//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//
import Foundation

package struct SymbolsFileRecord: RecordDecodable {
    package static let recordType = "SymbolsFile"
    package static let idField = "uuid"
    package static let imageField = "image_uuid"
    package static let dataField = "file"
    package static let dateField = "date"
    package static let desiredKeys = [dataField]

    package let record: Record
    package let data: Data

    init(image: UUID, data: Data, date: Date) {
        let id = UUID(symbolsFile: image).uuidString
        var record = Record(recordType: Self.recordType, recordID: id)
        record[Self.idField] = id
        record[Self.imageField] = image.uuidString
        record[Self.dataField] = data
        record[Self.dateField] = date

        self.record = record
        self.data = data
    }

    package init(record: Record) throws {
        guard let data: Data = record[Self.dataField] else {
            throw IncompleteSymbolsFileError(recordID: record.recordID)
        }

        self.record = record
        self.data = data
    }
}

private struct IncompleteSymbolsFileError: Error {
    let recordID: String
}
