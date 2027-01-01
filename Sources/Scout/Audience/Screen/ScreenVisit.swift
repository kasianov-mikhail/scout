//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

/// A visible screen that ``Runtime/openScreen(name:)`` recorded.
public struct ScreenVisit: Sendable {
    let id: UUID
    let runtime: Runtime

    /// Records that the screen is no longer visible.
    public func end() {
        runtime.record { $0.hide(visitID: id) }
    }
}
