//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

typealias MetricReadings = [AlertMetric: MetricReading]

@MainActor
final class AlertEngine {
    private let registry: AlertRegistry
    private let notifier: AlertNotifier?

    init(registry: AlertRegistry, notifier: AlertNotifier?) {
        self.registry = registry
        self.notifier = notifier
    }

    func statuses(in database: SeriesReader, now: Date = .now) async throws -> [AlertStatus] {
        try Task.checkCancellation()
        let rules = try registry.rules()
        let period = AlertScale(horizonDate: now.startOfHour)
        let readings = try await readings(for: rules.map(\.metric), in: database, period: period)
        try Task.checkCancellation()

        return try rules.compactMap { rule in
            guard let reading = readings[rule.metric] else {
                return nil
            }
            let outcome = rule.outcome(
                reading: reading,
                state: try registry.state(for: rule),
                now: now
            )
            return AlertStatus(
                rule: rule,
                outcome: outcome,
                reading: reading,
                notified: try registry.notified(for: rule)
            )
        }
    }

    private func readings(for metrics: [AlertMetric], in database: SeriesReader, period: AlertScale) async throws -> MetricReadings {
        let names = Set(metrics.compactMap(\.eventName))
        let range = period.previousRange.lowerBound..<period.initialRange.upperBound

        return try await withThrowingTaskGroup(of: MetricReadings.self) { group in
            if !names.isEmpty {
                group.addTask {
                    let query = EventSeriesBatchQuery(names: names, bucket: .hour, range: range)
                    let series = try await database.eventSeries(matching: query)
                    return await series.eventReadings(for: names, period: period)
                }
            }

            if metrics.contains(.crashFreeSessions) {
                group.addTask {
                    let points = try await StabilityPoints(database: database, range: range)
                    return [.crashFreeSessions: MetricReading(stability: points, period: period)]
                }
            }

            var readings: MetricReadings = [:]
            for try await result in group {
                readings.merge(result) { _, value in value }
            }
            return readings
        }
    }

    @discardableResult
    func run(in database: SeriesReader) async throws -> [AlertStatus] {
        let statuses = try await statuses(in: database)

        for status in statuses {
            try registry.remember(status.outcome.state, for: status.rule)
            if status.isArmed {
                try registry.forgetNotified(for: status.rule)
            }
        }

        if let delivery = await notifier?.deliver(statuses) {
            let deliveredAt = Date()
            for status in delivery.delivered {
                try registry.rememberNotified(deliveredAt, for: status.rule)
            }
            for status in delivery.undelivered {
                try registry.remember(.armed, for: status.rule)
            }
        }

        return statuses
    }
}

extension [MetricSeries] {
    fileprivate func eventReadings(for names: Set<String>, period: AlertScale) async -> MetricReadings {
        let byName = Dictionary(grouping: self, by: \.name)

        @Sendable func reading(for name: String) -> MetricReading {
            let points: [ChartPoint<Int>] = byName[name, default: []].flatMap { $0.chartPoints() }
            return MetricReading(points: points, period: period)
        }

        if names.count == 1, let name = names.first {
            return [.eventCount(name: name): reading(for: name)]
        }

        return await withTaskGroup(of: (AlertMetric, MetricReading).self) { group in
            for name in names {
                group.addTask {
                    (.eventCount(name: name), reading(for: name))
                }
            }

            var readings: MetricReadings = [:]
            for await (metric, reading) in group {
                readings[metric] = reading
            }
            return readings
        }
    }
}
