//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

extension DemoMetrics {
    init(day: Date, layer: Int, outage: Bool = false) {
        var random = DemoRandom(seed: day.demoSeed(layer: layer, stream: 0x0FF1_CE_5EED))
        var samples: [DemoSample] = []

        let incident = day.isDemoIncidentDay

        func moments(perDay: Int, _ body: (Date) -> Void) {
            for slot in 0..<perDay {
                let offset = TimeInterval(slot) * (.day / TimeInterval(perDay))
                body(day.addingTimeInterval(offset + random.double(in: 60...900)))
            }
        }

        func telemetry(_ names: [String], category: String, values: MetricSeriesQuery.Values, perDay: Int, _ value: (inout DemoRandom) -> Double) {
            for name in names {
                moments(perDay: perDay) { date in
                    samples.append(
                        DemoSample(
                            name: name,
                            category: category,
                            source: .metric,
                            date: date,
                            values: values,
                            value: value(&random)
                        )
                    )
                }
            }
        }

        telemetry(Self.counters, category: Telemetry.Export.counter.rawValue, values: .int, perDay: 6) {
            Double($0.int(in: 0...40))
        }
        telemetry(["bytes_downloaded_mb"], category: Telemetry.Export.floatingCounter.rawValue, values: .double, perDay: 6) {
            $0.double(in: 0...12)
        }
        telemetry(["memory_usage_mb", "active_connections"], category: Telemetry.Export.meter.rawValue, values: .double, perDay: 6) {
            $0.double(in: 120...480)
        }
        telemetry(Self.recorders, category: Telemetry.Export.recorder.rawValue, values: .int, perDay: 6) {
            Double($0.int(in: 200...9000))
        }
        telemetry(Self.timers, category: Telemetry.Export.timer.rawValue, values: .double, perDay: 6) {
            $0.double(in: 0.04...0.32)
        }

        let traffic: [(hour: Int, share: Double)] = [
            (0, 0.12), (8, 0.55), (12, 0.82), (16, 0.72), (20, 1),
        ]
        let weekday = Calendar.utc.component(.weekday, from: day)
        let dayScale = weekday == 1 || weekday == 7 ? 0.65 : 1.0

        func appendBins(_ weights: [Double], categories: [String], name: String, date: Date, count: Int) {
            let total = weights.reduce(0, +)
            var running = 0.0
            var previous = 0
            for (category, weight) in zip(categories, weights) {
                running += weight
                let cumulative = Int((Double(count) * running / total).rounded())
                if cumulative > previous {
                    samples.append(DemoSample(name: name, category: category, source: .metric, date: date, value: Double(cumulative - previous)))
                }
                previous = cumulative
            }
        }

        func histogram(name: String, categories: [String], center: Double, scale: Double, network: Bool = false) {
            for slot in traffic {
                let date = day.addingTimeInterval(Double(slot.hour * 3600 + 300))
                let peak = Double(categories.count) * (center + (incident ? 0.18 : 0)) + random.double(in: -0.5...0.5)
                let weights = categories.indices.map { exp(-pow(Double($0) - peak, 2) / 3) }
                let count = Int((scale * slot.share * dayScale * random.double(in: 0.9...1.1)).rounded())
                appendBins(weights, categories: categories, name: name, date: date, count: count)
                if network {
                    let statuses = incident ? [0.83, 0.03, 0.05, 0.09] : [0.94, 0.03, 0.025, 0.005]
                    appendBins(statuses, categories: StatusBuckets.categories, name: name, date: date, count: count)
                }
            }
        }

        if Int(day.timeIntervalSince1970 / .day).isMultiple(of: 20) {
            for name in Self.counters + ["bytes_downloaded_mb"] {
                samples.append(DemoSample(name: name, category: ResetMarker.category, source: .metric, date: day))
            }
        }

        for endpoint in Self.endpoints {
            histogram(
                name: endpoint,
                categories: LatencyBuckets.categories,
                center: 0.45,
                scale: 520,
                network: true
            )
        }

        for name in Self.timers {
            histogram(
                name: name,
                categories: LatencyBuckets.categories,
                center: 0.38,
                scale: 140
            )
        }
        for name in Self.recorders {
            histogram(
                name: name,
                categories: RecorderBuckets.categories,
                center: 0.55,
                scale: 140
            )
        }

        if outage {
            let start = day.addingTimeInterval(14 * 3600 + 40 * 60)
            for endpoint in Self.endpoints {
                for offset in stride(from: 0, to: 40 * 60, by: 10 * 60) {
                    let date = start.addingTimeInterval(Double(offset))
                    let count = 70
                    appendBins([0, 0, 0, 1], categories: StatusBuckets.categories, name: endpoint, date: date, count: count)
                    appendBins([1], categories: Array(LatencyBuckets.categories.suffix(1)), name: endpoint, date: date, count: count)
                }
            }
        }

        self.samples = samples
    }
}
