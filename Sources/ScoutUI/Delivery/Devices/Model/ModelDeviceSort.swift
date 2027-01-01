//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

struct ModelDeviceSort {
    enum Column: String {
        case lastSeen = "LAST SEEN"
        case sessions = "SESSIONS"
        case os = "OS"
        case crashes = "CRASHES"
    }

    private(set) var column = Column.lastSeen
    private(set) var isDescending = true

    mutating func select(_ column: Column) {
        isDescending = self.column != column || !isDescending
        self.column = column
    }

    func sorted(_ devices: [DeviceSummary]) -> [DeviceSummary] {
        devices.sorted { first, second in
            let (lhs, rhs) = isDescending ? (second, first) : (first, second)

            switch column {
            case .lastSeen:
                return lhs.lastSeen < rhs.lastSeen
            case .sessions:
                return lhs.sessions < rhs.sessions
            case .os:
                return lhs.osVersion.compare(rhs.osVersion, options: .numeric) == .orderedAscending
            case .crashes:
                return lhs.crashes < rhs.crashes
            }
        }
    }
}
