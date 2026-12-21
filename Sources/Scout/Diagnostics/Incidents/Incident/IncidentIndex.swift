//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

package struct IncidentIndex: Equatable, Sendable {
    package let tallies: [IncidentTally]

    package let unkeyed: Range<Date>?

    package let isPartial: Bool

    package init(tallies: [IncidentTally], unkeyed: Range<Date>?, isPartial: Bool = false) {
        self.tallies = tallies
        self.unkeyed = unkeyed
        self.isPartial = isPartial
    }
}
