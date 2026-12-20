//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct RetentionWeekRow: View {
    let week: RetentionWeek
    let maxInstalls: Int
    let showsDivider: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: .space8) {
                Text(verbatim: week.label)
                    .font(.sansCaption)
                    .frame(width: 52, alignment: .leading)

                RetentionBar(week: week, maxInstalls: maxInstalls)

                RetentionValueLabel(kept: week.keptLabel, rate: week.rateLabel, pending: week.pendingLabel)
                    .frame(width: 76, alignment: .trailing)
            }
            .lineLimit(1)
            .frame(height: .rowRegular)

            if showsDivider {
                Separator.dashed
            }
        }
    }
}

#Preview {
    ScrollView {
        LazyVStack(alignment: .leading, spacing: 0) {
            ForEach([RetentionWeek].samples) { week in
                RetentionWeekRow(week: week, maxInstalls: [RetentionWeek].samples.maxInstalls, showsDivider: week.kept != nil)
            }
        }
        .padding(.horizontal, .spaceGutter)
    }
    .scrollIndicators(.hidden)
}
