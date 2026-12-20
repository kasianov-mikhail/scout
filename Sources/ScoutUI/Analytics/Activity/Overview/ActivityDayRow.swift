//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct ActivityDayRow: View {
    let row: ActivityRow

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: .space8) {
                Text(verbatim: row.dayLabel)
                    .font(.sansRow)
                    .frame(width: 64, alignment: .leading)

                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: .radiusBar)
                            .fill(Color.tintSuccess)
                        RoundedRectangle(cornerRadius: .radiusBar)
                            .fill(Color.fillSuccess)
                            .frame(width: proxy.size.width * row.fraction)
                            .animation(.barResize, value: row.fraction)
                    }
                }
                .frame(height: 8)

                Text(verbatim: row.valueLabel)
                    .font(.monoRow)
                    .frame(width: 52, alignment: .trailing)

                Text(verbatim: row.deltaLabel)
                    .font(.sansCaption)
                    .foregroundStyle(row.isRising ? Color.textSuccess : Color.textMuted)
                    .frame(width: 52, alignment: .trailing)
            }
            .frame(height: .rowCompact)

            if !row.isOldest {
                Separator.dashed
            }
        }
    }
}

#Preview {
    let series = ActivitySeries(
        points: ActivityPoint.samples,
        metric: .daily,
        now: Date()
    )

    ScrollView {
        LazyVStack(alignment: .leading, spacing: 0) {
            ForEach(series.rows) { row in
                ActivityDayRow(row: row)
            }
        }
        .padding(.horizontal, .spaceGutter)
    }
    .scrollIndicators(.hidden)
}
