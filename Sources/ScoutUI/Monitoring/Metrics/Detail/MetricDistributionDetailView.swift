//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import SwiftUI

struct MetricDistributionDetailView<H: QuantileHistogram>: View {
    let name: String
    let telemetry: Telemetry.Export

    @Binding var range: MetricRange

    @State private var quantile: MetricQuantile
    @StateObject var provider: MetricDistributionProvider<H>
    @Environment(\.database) private var database

    init(name: String, telemetry: Telemetry.Export, categories: [String], range: Binding<MetricRange>, result: ProviderResult<MetricDistribution<H>>? = nil) {
        self.name = name
        self.telemetry = telemetry
        self._range = range
        self._quantile = State(wrappedValue: telemetry == .timer ? .p90 : .p50)
        self._provider = StateObject(wrappedValue: MetricDistributionProvider(result, name: name, categories: categories, range: range.wrappedValue))
    }

    var body: some View {
        Group {
            if case .failure(let error) = result {
                ErrorView(error: error) {
                    await provider.fetchAgain(in: database)
                }
            } else if isEmpty {
                VStack(spacing: 0) {
                    RangeStrip(selection: $range, ranges: MetricRange.allCases, title: \.title)

                    Placeholder(
                        text: "No data",
                        systemImage: "chart.bar",
                        description: "No values have been recorded for this metric in this period"
                    )
                }
            } else {
                ScrollView {
                    if case .success(let distribution) = result {
                        content(distribution)
                            .transition(.opacity)
                    } else {
                        MetricDetailPlaceholder(kind: .distribution(telemetry), range: $range)
                            .transition(.opacity)
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
        .animation(.easeOut(duration: 0.2), value: result == nil)
        .loadingInk(isLoading: result == nil)
        .task(id: range) { [range] in
            await provider.load(range, in: database)
        }
    }

    private var result: ProviderResult<MetricDistribution<H>>? {
        provider.range == range ? provider.result : nil
    }

    private var isEmpty: Bool {
        guard case .success(let distribution) = result else {
            return false
        }
        return distribution.histogram(range: range, now: Date()).total == 0
    }

    private func content(_ distribution: MetricDistribution<H>) -> some View {
        let now = Date()
        let format = MetricValueFormat(telemetry: telemetry)
        let summary = distribution.summary(range: range, now: now)
        let previous = distribution.previousSummary(range: range, now: now)
        let samples = distribution.histogram(range: range, now: now).total
        let buckets = distribution.buckets(range: range, quantile: quantile, now: now)
        let histogram = distribution.histogram(range: range, now: now)

        return LazyVStack(alignment: .leading, spacing: 0) {
            RangeStrip(selection: $range, ranges: MetricRange.allCases, title: \.title)

            MetricQuantileSelector(
                summary: summary,
                previous: previous,
                telemetry: telemetry,
                format: format,
                selection: $quantile
            )
            .padding(.top, .space4)
            .padding(.horizontal, .spaceGutter)

            Text(verbatim: "\(samples.formatted(.number.locale(Locale(identifier: "en_US")))) samples · change \(range.headlineComparison)")
                .font(.sansCaption)
                .foregroundStyle(Color.textMuted)
                .padding(.top, .space8)
                .padding(.horizontal, .spaceGutter)
                .frame(maxWidth: .infinity, alignment: .leading)

            MetricChart(buckets: buckets, style: .line(filled: true), format: format)
                .padding(.top, .space16)
                .padding(.horizontal, .spaceGutter)

            MetricAxisLabels(labels: range.axisLabels(now: now))
                .padding(.horizontal, .spaceGutter)

            MetricLegend(title: range.previousTitle, note: nil)
                .padding(.horizontal, .spaceGutter)

            Section {
                Header(title: "Distribution", note: distributionCaption)
                Separator()
            } content: {
                MetricHistogramChart(
                    counts: histogram.counts,
                    bounds: H.bounds,
                    percentiles: summary,
                    format: histogramFormat
                )
            }

            Section(rowEdges: .vertical) {
                Header(title: range.sectionTitle, note: "\(quantile.title.lowercased()) \(range.comparisonTitle)")
                Separator()
            } content: {
                ForEach(buckets.rows) { row in
                    MetricBucketRow(
                        row: row,
                        label: range.rowLabel(date: row.date),
                        format: format,
                        tone: .neutral
                    )
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ChartExportButton(title: name, rangeLabel: range.title) {
                    MetricChart(buckets: buckets, style: .line(filled: true), format: format)
                }
            }
        }
    }

    private var distributionCaption: String {
        range.caption(unit: telemetry == .timer ? "ms" : nil)
    }

    private var histogramFormat: MetricHistogramFormat {
        telemetry == .timer ? .timer : .recorder
    }
}

#Preview("Timer") {
    NavigationStack {
        MetricDistributionDetailView<LatencyHistogram>(
            name: "http.request.duration",
            telemetry: .timer,
            categories: LatencyBuckets.categories,
            range: .constant(.today),
            result: .success(.sample)
        )
        .monospacedNavigationTitle(en: "http.request.duration")
    }
}

#Preview("Recorder") {
    NavigationStack {
        MetricDistributionDetailView<RecorderHistogram>(
            name: "image.upload_kb",
            telemetry: .recorder,
            categories: RecorderBuckets.categories,
            range: .constant(.today),
            result: .success(.sample)
        )
        .monospacedNavigationTitle(en: "image.upload_kb")
    }
}
