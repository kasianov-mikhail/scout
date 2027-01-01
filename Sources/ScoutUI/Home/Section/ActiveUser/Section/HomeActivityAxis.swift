//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import SwiftUI

struct HomeActivityAxis: View {
    let start: Date
    let end: Date

    var startLabel: String {
        DateFormatter.monthDay.string(from: start)
    }

    var middleLabel: String {
        let middle = start.addingTimeInterval(end.timeIntervalSince(start) / 2)
        return DateFormatter.monthDay.string(from: middle)
    }

    let endLabel = "today"

    var body: some View {
        AxisLabelRow(start: startLabel, middle: middleLabel, end: endLabel, topInset: 6, design: .monospaced)
    }
}
