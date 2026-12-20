//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct RetentionSegmentDetailView: View {
    let segment: RetentionSegment
    let cohort: RetentionCohort
    let cohorts: [RetentionCohort]

    var body: some View {
        let detail = RetentionSegmentDetail(segment: segment, cohort: cohort, cohorts: cohorts, now: Date())

        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                RetentionHero(value: detail.installsLabel, subtitle: detail.subtitle, showsSeparator: false)
                    .padding(.horizontal, .spaceGutter)

                Section(rowEdges: .vertical) {
                    Header(title: "Come back on", note: "│ whole week")
                    Separator()
                } content: {
                    ForEach(Array(detail.days.enumerated()), id: \.element.id) { index, day in
                        RetentionDayRow(value: day, showsDivider: index < detail.days.count - 1)
                    }
                }

                Section {
                    Header(title: "Stability")
                    Separator()
                } content: {
                    RetentionStabilitySection(crash: detail.crash, hang: detail.hang)
                }

                if !detail.weeks.isEmpty {
                    Section(rowEdges: .vertical) {
                        Header(title: "\(segment.name) by week", note: "day 7")
                        Separator()
                    } content: {
                        ForEach(Array(detail.weeks.enumerated()), id: \.element.id) { index, week in
                            RetentionSegmentWeekRow(week: week, showsDivider: index < detail.weeks.count - 1)
                        }
                    }
                }
            }
        }
        .scrollIndicators(.hidden)
        .navigationTitle(en: segment.name)
        .inlineNavigationTitle()
    }
}

private struct RetentionSegmentWeekRow: View {
    let week: RetentionSegmentWeek
    let showsDivider: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: .space8) {
                Text(verbatim: week.dateLabel)
                    .font(week.isCurrent ? .sansRowStrong : .sansRow)
                    .frame(width: 64, alignment: .leading)

                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: .radiusBlock)
                            .fill(Color.surfaceSkeleton)

                        LeftRoundedRectangle(cornerRadius: .radiusBlock)
                            .fill(week.isCurrent ? Color.fillSuccess : Color.fillLevel)
                            .frame(width: proxy.size.width * week.fraction)
                            .animation(.barResize, value: week.fraction)
                    }
                }
                .frame(height: 10)

                RetentionValueLabel(kept: week.keptLabel, rate: week.rateLabel, pending: nil)
                    .frame(width: 76, alignment: .trailing)
            }
            .frame(height: .rowCompact)

            if showsDivider {
                Separator.dashed
            }
        }
    }
}

#Preview("RetentionSegmentDetailView") {
    let cohort = RetentionCohort.samples[0]

    NavigationStack {
        RetentionSegmentDetailView(segment: cohort.segments[2], cohort: cohort, cohorts: .samples)
    }
}
