//
// Copyright 2024 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import CoreData
import Logging

package typealias EventLevel = Logger.Level

extension LogEvent {
    func log(date: Date, identity: Identity.Snapshot, context: NSManagedObjectContext) throws {
        let object = context.insert(EventEntry.self)

        object.eventID = UUID()
        object.date = date
        try context.link(entry: object, identity: identity, date: date)
        object.level = level.rawValue
        object.name = message.description

        if let params = metadata?.compactMapValues(\.stringValue) {
            object.params = try JSONEncoder().encode(params)
            object.paramCount = Int64(params.count)
        }

        object.session?.registerEvent()
    }
}

extension Logger.MetadataValue {
    fileprivate var stringValue: String? {
        switch self {
        case .string(let string):
            string
        case .stringConvertible(let convertible):
            convertible.description
        case .array(let array):
            array.compactMap(\.stringValue).joined(separator: ", ")
        case .dictionary(let dictionary):
            dictionary.compactMapValues(\.stringValue)
                .sorted(by: { $0.key < $1.key })
                .map { "\($0.key): \($0.value)" }
                .joined(separator: ", ")
        }
    }
}
