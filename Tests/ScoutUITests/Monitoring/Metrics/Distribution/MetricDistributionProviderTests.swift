//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import Foundation
import Scout
import Testing

@testable import ScoutUI
@testable import Support

@MainActor
struct MetricDistributionProviderTests {
    let now = Date(year: 2026, month: 6, day: 10, hour: 14, minute: 30)

    @Test(arguments: MetricRange.allCases)
    func requestsBothPeriods(range: MetricRange) async throws {
        let database = DistributionReader()
        let provider = MetricDistributionProvider<LatencyHistogram>(name: "latency", categories: LatencyBuckets.categories, range: range, now: { now })
        let distribution = try await provider.fetch(in: database)
        let current = range.range(now: now)
        let queries = await database.queries

        #expect(queries.count == 1)
        let query = try #require(queries.first)
        #expect(query.name == "latency")
        #expect(query.values == .int)
        #expect(query.reduce == .sum)
        #expect(query.bucket == range.bucket)

        #expect(query.range.lowerBound == range.shifted(current).lowerBound)
        #expect(query.range.upperBound == min(current.upperBound, now.startOfDay.addingDay()))
        #expect(distribution.isEmpty)
    }

    @Test func sparseComparison() async throws {
        let categories = RecorderBuckets.categories
        let date = now.startOfHour

        let database = ServerStub(metrics: [
            MetricSeries(
                name: "size", category: categories[0],
                points: [
                    MetricSeriesPoint(date: date, value: 80),
                    MetricSeriesPoint(date: date.addingDay(-1), value: 100),
                ]),
            MetricSeries(name: "size", category: categories[1], points: [MetricSeriesPoint(date: date, value: 20)]),
            MetricSeries(name: "size", category: "timer_le_1", points: [MetricSeriesPoint(date: date, value: 100)]),
        ])

        let provider = MetricDistributionProvider<RecorderHistogram>(name: "size", categories: categories, range: .today, now: { now })
        await provider.load(.today, in: database)
        let distribution = try #require(provider.result).get()
        let summary = try #require(distribution.summary(range: .today, now: now))
        let previous = try #require(distribution.previousSummary(range: .today, now: now))

        #expect(summary == Percentiles(p50: 0.625, p90: 1.5, p99: 1.95))
        #expect(previous == Percentiles(p50: 0.5, p90: 0.9, p99: 0.99))

        for quantile in MetricQuantile.allCases {
            let buckets = distribution.buckets(range: .today, quantile: quantile, now: now)
            #expect(buckets[13].value == nil)
            #expect(buckets[14].value == summary.value(quantile))
            #expect(buckets[14].previous == previous.value(quantile))
            #expect(buckets[15].isFuture)
        }

        await provider.load(.yesterday, in: database)
        let yesterday = try #require(provider.result).get()
        #expect(yesterday.summary(range: .yesterday, now: now) == previous)
        #expect(yesterday.previousSummary(range: .yesterday, now: now) == nil)
    }
}

private actor DistributionReader: SeriesReader {
    private(set) var queries: [MetricSeriesQuery] = []

    func metricSeries(matching query: MetricSeriesQuery) async throws -> [MetricSeries] {
        queries.append(query)
        return []
    }

    func eventSeries(matching query: EventSeriesQuery) async throws -> [MetricSeries] {
        Issue.record("Unexpected event query")
        return []
    }

    func lifecycleSeries(matching query: LifecycleSeriesQuery) async throws -> [MetricSeries] {
        Issue.record("Unexpected lifecycle query")
        return []
    }
}
