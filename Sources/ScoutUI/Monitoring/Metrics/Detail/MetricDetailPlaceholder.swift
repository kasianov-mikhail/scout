//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import SwiftUI

struct MetricDetailPlaceholder: View {
    enum Kind {
        case series(Telemetry.Export)
        case distribution(Telemetry.Export)
    }

    let kind: Kind

    @Binding var range: MetricRange

    var body: some View {
        let now = Date()
        let dates = placeholderRows(now: now)

        return LazyVStack(alignment: .leading, spacing: 0) {
            RangeStrip(selection: $range, ranges: MetricRange.allCases, title: \.title)

            switch kind {
            case .series(let telemetry):
                headline(telemetry)
                    .padding(.top, .space12)
                    .padding(.horizontal, .spaceGutter)

                chartSkeleton(height: 150, delay: 0.16)
                    .padding(.top, .space16)
                    .padding(.horizontal, .spaceGutter)

                MetricAxisLabels(labels: range.axisLabels(now: now))
                    .padding(.horizontal, .spaceGutter)

                MetricLegend(title: range.previousTitle, note: nil)
                    .padding(.horizontal, .spaceGutter)

                Section(rowEdges: .vertical) {
                    Header(title: range.sectionTitle, note: trailingTitle(telemetry))
                    Separator()
                } content: {
                    rows(dates: dates, now: now)
                }
            case .distribution(let telemetry):
                percentileSelector
                    .padding(.top, .space4)
                    .padding(.horizontal, .spaceGutter)

                SkeletonBar(width: 120, height: 9, delay: 0.08)
                    .matchingLineHeight(.sansCaption)
                    .padding(.top, .space8)
                    .padding(.horizontal, .spaceGutter)
                    .frame(maxWidth: .infinity, alignment: .leading)

                chartSkeleton(height: 150, delay: 0.16)
                    .padding(.top, .space16)
                    .padding(.horizontal, .spaceGutter)

                MetricAxisLabels(labels: range.axisLabels(now: now))
                    .padding(.horizontal, .spaceGutter)

                MetricLegend(title: range.previousTitle, note: nil)
                    .padding(.horizontal, .spaceGutter)

                Section {
                    Header(title: "Distribution", note: distributionCaption(telemetry))
                    Separator()
                } content: {
                    MetricHistogramChart(
                        counts: [],
                        bounds: telemetry == .timer ? LatencyHistogram.bounds : RecorderHistogram.bounds,
                        percentiles: nil,
                        format: telemetry == .timer ? .timer : .recorder,
                        isLoading: true
                    )
                }

                Section(rowEdges: .vertical) {
                    Header(title: range.sectionTitle, note: trailingTitle(telemetry))
                    Separator()
                } content: {
                    rows(dates: dates, now: now)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Loading"))
    }

    private func headline(_ telemetry: Telemetry.Export) -> some View {
        VStack(alignment: .leading, spacing: .space2) {
            HStack(alignment: .firstTextBaseline, spacing: .space8) {
                SkeletonBar(width: 74, height: 24, delay: 0.08)
                    .matchingLineHeight(.roundedNumberXL)

                if telemetry == .meter {
                    SkeletonBar(width: 74, height: 11, delay: 0.08)
                        .matchingLineHeight(.sansRow)
                }
            }

            SkeletonBar(width: 120, height: 9, delay: 0.08)
                .matchingLineHeight(.sansCaption)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("Counter loading") {
    NavigationStack {
        ScrollView {
            MetricDetailPlaceholder(kind: .series(.counter), range: .constant(.today))
        }
        .scrollIndicators(.hidden)
        .monospacedNavigationTitle(en: "checkout.completed")
    }
}

#Preview("Timer loading") {
    NavigationStack {
        ScrollView {
            MetricDetailPlaceholder(kind: .distribution(.timer), range: .constant(.today))
        }
        .scrollIndicators(.hidden)
        .monospacedNavigationTitle(en: "http.request.duration")
    }
}
