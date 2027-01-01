//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct SessionOverviewContent: View {
    let stats: SessionStatistics
    let loading: Bool

    private static let dayTitle = DateFormatter(format: "EEE, MMM d")

    @Namespace private var zoom
    @State private var period = 7
    @State private var week = 4
    @State private var weekday = 5

    var body: some View {
        let day = stats.selectedDay(week: week, weekday: weekday)

        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                RangeStrip(selection: $period, ranges: [7, 30]) { "\($0) days" }
                    .frame(height: 46)

                summary
                    .padding(.horizontal, .spaceGutter)
                    .frame(height: 36, alignment: .top)
                SectionGap()

                if loading {
                    SessionsPlaceholder()
                } else {
                    SessionCalendar(
                        stats: stats,
                        expanded: period == 30,
                        week: $week,
                        weekday: $weekday
                    )

                    Section {
                        Header(title: Self.dayTitle.string(from: day), note: "Sessions by hour")
                        Separator()
                    } content: {
                        SessionHourlyChart(hours: stats.hourly(day), day: day)
                    }

                    SectionGap()
                    Section(rowEdges: .vertical) {
                        SessionComparison(stats: stats, day: day)
                        Separator()
                        dayStatistics(day: day)
                    }
                }
            }
        }
        .onChange(of: period) { _ in
            week = 4
        }
    }

    @ViewBuilder
    private var summary: some View {
        if loading {
            SkeletonBar(width: 174, height: 11, delay: 0)
                .matchingLineHeight(.sansRow)
                .padding(.top, .space4)
        } else {
            let count = stats.days(period).reduce(0) { $0 + stats.totals[$1, default: 0] }

            HStack(spacing: 5) {
                Text(verbatim: count.formatted(.count))
                    .font(.sansSubheadline)
                Text(verbatim: "sessions · \(stats.periodLabel(period))")
                    .font(.sansRow)
                    .foregroundStyle(Color.textSecondary)
            }
            .padding(.top, .space4)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
        }
    }

    private func dayStatistics(day: Date) -> some View {
        NavigationLink {
            SessionDayView(stats: stats, day: day)
                .zoomTransition("dayStatistics", in: zoom)
        } label: {
            SectionLinkLabel(title: "View day statistics")
                .offset(y: -.space4)
                .zoomSource("dayStatistics", in: zoom)
        }
    }
}
