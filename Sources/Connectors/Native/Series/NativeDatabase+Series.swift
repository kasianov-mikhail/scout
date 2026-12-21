//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import ConnectorSupport
import Foundation
import Scout
import ScoutDB

extension NativeDatabase: SeriesReader {
    func eventSeries(matching query: EventSeriesQuery) async throws -> [MetricSeries] {
        let events = try await resolve().query(EventEntry.recordType)
        let filtered = query.name.map { events.filter("name", .equals, .string($0)) } ?? events
        return try await NativeEventScanner(query: query, events: filtered).series
    }

    func eventSeries(matching query: EventSeriesBatchQuery) async throws -> [MetricSeries] {
        guard !query.names.isEmpty else {
            return []
        }

        let events = try await resolve().query(EventEntry.recordType)
            .filter("name", .in, .strings(Array(query.names)))
        return try await NativeEventScanner(query: query, events: events).series
    }

    func lifecycleSeries(matching query: LifecycleSeriesQuery) async throws -> [MetricSeries] {
        try await NativeLifecycleScanner(query: query, store: resolve(), flights: flights).series
    }

    func metricSeries(matching query: MetricSeriesQuery) async throws -> [MetricSeries] {
        try await NativeMetricScanner(query: query, store: resolve()).series
    }

    func metricDistribution(matching query: MetricDistributionQuery) async throws -> [MetricSeries] {
        var keys: [String: SeriesKey] = [:]
        for category in query.categories {
            let group = CatalogEntry.encodeSeriesKey(category: category, name: query.name)
            keys[group] = SeriesKey(name: query.name, category: category, version: nil)
        }

        let points = try await resolve()
            .query(IntMetricsEntry.recordType)
            .filter(CatalogEntry.metricSeriesKey, .in, .strings(Array(keys.keys)))
            .series("value", metric: .sum, group: CatalogEntry.metricSeriesKey, range: query.readRange)

        var totals = SeriesTotals()
        for point in points {
            guard let key = keys[point.group] else {
                continue
            }
            totals.add(point.value, key: key, start: query.bucket.start(of: point.date))
        }

        return totals.series
    }
}

extension SeriesQuery {
    var readRange: Range<Date> {
        bucket.start(of: range.lowerBound)..<range.upperBound
    }
}
