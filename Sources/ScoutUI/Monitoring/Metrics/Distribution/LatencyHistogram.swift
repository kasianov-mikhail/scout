//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import Foundation
import Scout

struct LatencyHistogram: Equatable {
    var counts: [Int]

    static let bucketCount = categories.count

    init() {
        counts = Array(repeating: 0, count: Self.bucketCount)
    }
}

extension LatencyHistogram: TelemetryHistogram {
    static let telemetry = Telemetry.Export.timer
    static let categories = LatencyBuckets.categories
    static let bounds = LatencyBuckets.boundsMilliseconds.map { TimeInterval($0) / 1_000 }

    static func bucketIndex(of category: String) -> Int? {
        LatencyBuckets.index(of: category)
    }
}
