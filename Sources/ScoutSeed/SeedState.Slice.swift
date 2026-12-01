//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import DemoConnector
import Foundation
import Scout

extension SeedState {
    struct Slice: Codable {
        let start: Date
        let end: Date
        let target: Date
        var offset = 0
        var pending: Int?

        var range: Range<Date> { start..<end }

        func records(layer: Int, startingAt origin: Date) -> [Record] {
            DemoGenerator.records(in: range, layer: layer, startingAt: origin).sorted {
                ($0.recordType, $0.recordID) < ($1.recordType, $1.recordID)
            }
        }
    }
}
