//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import Foundation

package enum LatencyBuckets {
    package static let boundsMilliseconds = [1, 2, 5, 10, 25, 50, 100, 250, 500, 1_000, 2_500, 5_000, 10_000, 30_000]

    private static let categoryPrefix = "timer_le_"
    private static let overflowSuffix = "inf"

    package static let categories =
        boundsMilliseconds.map { categoryPrefix + String($0) } + [categoryPrefix + overflowSuffix]

    static func category(for seconds: TimeInterval) -> String {
        let milliseconds = seconds * 1_000
        let index = boundsMilliseconds.firstIndex { milliseconds <= Double($0) }
        return categories[index ?? boundsMilliseconds.count]
    }

    package static func index(of category: String) -> Int? {
        categories.firstIndex(of: category)
    }
}
