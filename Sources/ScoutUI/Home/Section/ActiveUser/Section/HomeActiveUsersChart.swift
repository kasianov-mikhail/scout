//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import SwiftUI

struct HomeActiveUsersChart: View {
    let metric: ActiveUsersMetric
    let start: Date
    let end: Date

    var body: some View {
        let axis = HomeActivityAxis(start: start, end: end)

        return BarChart(
            values: metric.series,
            startLabel: axis.startLabel,
            middleLabel: axis.middleLabel,
            endLabel: axis.endLabel,
            height: 72,
            spacing: .space2,
            cornerRadius: .radiusBar,
            labelGap: 6,
            labelDesign: .monospaced,
            accent: metric.series.indices.last.map { BarChart.Accent(index: $0, color: metric.kind.accent) },
            roundBottomCorners: false,
            days: metric.series.indices.map { start.addingDay($0) }
        )
    }
}

#Preview {
    HomeActiveUsersChart(metric: ActiveUsers.sample.metrics[0], start: ActiveUsers.sample.start, end: ActiveUsers.sample.end)
        .padding()
}
