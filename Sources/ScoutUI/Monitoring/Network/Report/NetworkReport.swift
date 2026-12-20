//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import Foundation
import Scout

struct NetworkReport {
    let distributions: [String: TimerDistribution]
    let statuses: [String: StatusDistribution]

    private struct VersionMetrics {
        let status: StatusDistribution
        let latency: TimerDistribution
    }

    private var metricsByVersion: [String: [String: VersionMetrics]] = [:]

    let combined: TimerDistribution
    let bucket: SeriesBucket

    init(distributions: [String: TimerDistribution], statuses: [String: StatusDistribution], bucket: SeriesBucket) {
        self.distributions = distributions
        self.statuses = statuses
        self.bucket = bucket

        var merged: [Date: LatencyHistogram] = [:]
        for distribution in distributions.values {
            for (date, histogram) in distribution.histograms {
                merged[date] = merged[date, default: LatencyHistogram()] + histogram
            }
        }
        self.combined = TimerDistribution(histograms: merged)
    }

    init(series: [MetricSeries], bucket: SeriesBucket) {
        var latency: [String: [MetricSeries]] = [:]
        var status: [String: [MetricSeries]] = [:]
        var versions: [String: [String: [MetricSeries]]] = [:]

        for singleSeries in series {
            guard let category = singleSeries.category else {
                continue
            }

            if LatencyBuckets.index(of: category) != nil {
                latency[singleSeries.name, default: []].append(singleSeries)
            } else if StatusBuckets.index(of: category) != nil {
                status[singleSeries.name, default: []].append(singleSeries)
            } else {
                continue
            }

            if let version = singleSeries.version, !version.isEmpty {
                versions[singleSeries.name, default: [:]][version, default: []].append(singleSeries)
            }
        }

        self.init(
            distributions:
                latency
                .filter { status.keys.contains($0.key) || NetworkEndpoint.isEndpointName($0.key) }
                .mapValues(TimerDistribution.init),
            statuses: status.mapValues(StatusDistribution.init),
            bucket: bucket
        )

        for (name, groups) in versions {
            metricsByVersion[name] = groups.compactMapValues { series in
                let hasStatus = series.contains { $0.category.flatMap(StatusBuckets.index) != nil }
                guard hasStatus || NetworkEndpoint.isEndpointName(name) else {
                    return nil
                }
                return VersionMetrics(status: StatusDistribution(series: series), latency: TimerDistribution(series: series))
            }
        }
    }

    func versions(name: String, range: Range<Date>) -> [NetworkEndpoint] {
        let groups = metricsByVersion[name] ?? [:]
        return groups.compactMap { version, metrics -> NetworkEndpoint? in
            let breakdown = metrics.status.summary(in: range, bucket: bucket)
            let histogram = metrics.latency.histogram(in: range, bucket: bucket)
            let row = NetworkEndpoint(name: version, breakdown: breakdown, histogram: histogram)
            return row.requests > 0 ? row : nil
        }
        .sorted { lhs, rhs in
            lhs.requests == rhs.requests ? lhs.name > rhs.name : lhs.requests > rhs.requests
        }
    }
}
