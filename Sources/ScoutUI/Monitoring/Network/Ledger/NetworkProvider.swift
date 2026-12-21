//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

@MainActor
final class NetworkProvider: ObservableObject, SeriesProvider {
    @Published var result: ProviderResult<NetworkReport>?
    @Published private(set) var query: NetworkQuery

    private let now: () -> Date
    private var fetchedAt: Date?

    init(_ result: ProviderResult<NetworkReport>? = nil, query: NetworkQuery = NetworkQuery(range: .today), now: @escaping () -> Date = Date.init) {
        self.result = result
        self.query = query
        self.now = now
    }

    convenience init(endpoint name: String, range: NetworkRange, overview: NetworkProvider?) {
        let clock = overview?.now ?? Date.init
        let detail = NetworkQuery(range: range, name: name, detailed: true, now: clock())

        self.init(query: detail, now: clock)

        guard let overview, overview.query.name == nil, overview.query.range == detail.range, overview.query.bucket == detail.bucket else {
            return
        }
        guard case .success(let report) = overview.result, report.bucket == detail.bucket else {
            return
        }

        result = .success(NetworkReport(report, endpoint: name))
        fetchedAt = overview.fetchedAt
    }

    func follow(_ range: NetworkRange, in database: DatabaseReader) async {
        while !Task.isCancelled {
            let midnight = now().startOfDay.addingDay()
            await load(range, in: database)

            try? await Task.sleep(for: .seconds(midnight.timeIntervalSince(now())))
        }
    }

    func load(_ range: NetworkRange, in database: DatabaseReader) async {
        let now = now()

        let next = NetworkQuery(
            range: range,
            name: query.name,
            detailed: query.name != nil,
            now: now
        )

        if query != next {
            query = next
            result = nil
            fetchedAt = nil
        }

        // Match the dashboard's 12-second refresh interval, but never skip a new hour.
        if let fetchedAt, case .success = result, fetchedAt.startOfHour != now.startOfHour || now.timeIntervalSince(fetchedAt) >= 12 {
            await fetchLatest(in: database)
        } else {
            await fetchIfNeeded(in: database)
        }
    }

    func fetch(in database: SeriesReader) async throws -> NetworkReport {
        let request = query
        let started = now()

        let series: [MetricSeries]
        do {
            if let name = request.name {
                let categories = LatencyBuckets.categories + StatusBuckets.categories
                let distribution = MetricDistributionQuery(name: name, categories: categories, bucket: request.bucket, range: request.range)

                series = try await database.metricDistribution(matching: distribution)
            } else {
                let metrics = MetricSeriesQuery(values: .int, bucket: request.bucket, range: request.range)
                series = try await database.metricSeries(matching: metrics)
            }
        } catch _ where query != request {
            throw CancellationError()
        }

        guard query == request, !Task.isCancelled else {
            throw CancellationError()
        }
        fetchedAt = started
        return NetworkReport(series: series, bucket: request.bucket)
    }
}
