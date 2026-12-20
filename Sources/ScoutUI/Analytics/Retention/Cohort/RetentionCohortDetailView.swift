//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct RetentionCohortDetailView: View {
    let cohort: RetentionCohort
    let cohorts: [RetentionCohort]

    var body: some View {
        let detail = RetentionCohortDetail(cohort: cohort, cohorts: cohorts, now: Date())

        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                RetentionHero(value: detail.installsLabel, subtitle: detail.subtitle, showsSeparator: false)
                    .padding(.horizontal, .spaceGutter)

                Section(rowEdges: .vertical) {
                    Header(title: "Come back on", note: "│ \(detail.averageNote)")
                    Separator()
                } content: {
                    ForEach(Array(detail.days.enumerated()), id: \.element.id) { index, day in
                        RetentionDayRow(value: day, showsDivider: index < detail.days.count - 1)
                    }
                }

                if !detail.segments.isEmpty {
                    Section(rowEdges: .vertical) {
                        Header(title: "By OS version", note: "day 7")
                        Separator()
                    } content: {
                        ForEach(Array(detail.segments.enumerated()), id: \.element.id) { index, segment in
                            NavigationLink {
                                RetentionSegmentDetailView(segment: segment.segment, cohort: cohort, cohorts: cohorts)
                            } label: {
                                RetentionSegmentRow(value: segment, showsDivider: index < detail.segments.count - 1)
                                    .contentShape(.rect)
                            }
                            .buttonStyle(.solid)
                        }
                    }
                }
            }
        }
        .scrollIndicators(.hidden)
        .navigationTitle(en: "Week of \(cohort.label)")
        .inlineNavigationTitle()
    }
}

private struct RetentionSegmentRow: View {
    let value: RetentionSegmentValue
    let showsDivider: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: .space8) {
                VStack(alignment: .leading, spacing: .space2) {
                    Text(verbatim: value.name)
                        .font(.sansRow)
                        .lineLimit(1)

                    HStack(spacing: 0) {
                        Text(verbatim: "\(value.installsLabel) · ")
                            .foregroundStyle(Color.textMuted)

                        Text(verbatim: value.crashRateLabel)
                            .foregroundStyle(Color.textDanger)

                        Text(verbatim: " crashed")
                            .foregroundStyle(Color.textMuted)
                    }
                    .font(.sansCaption)
                }

                Spacer(minLength: 0)

                RetentionValueLabel(kept: value.keptLabel, rate: value.rateLabel, pending: value.pendingLabel)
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

#Preview("RetentionCohortDetailView") {
    NavigationStack {
        RetentionCohortDetailView(cohort: RetentionCohort.samples[0], cohorts: .samples)
    }
}
