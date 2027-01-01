//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import Foundation
import Scout

@MainActor
final class MetricDistributionProvider<H: TelemetryHistogram>: ObservableObject, SeriesProvider {
    @Published var result: ProviderResult<MetricDistribution<H>>?
    private(set) var range: MetricRange

    private let name: String
    private let now: () -> Date

    init(_ result: ProviderResult<Output>? = nil, name: String, range: MetricRange = .today, now: @escaping () -> Date = Date.init) {
        self.name = name
        self.result = result
        self.range = range
        self.now = now
    }

    func load(_ selection: MetricRange, in database: DatabaseReader) async {
        guard !Task.isCancelled else {
            return
        }

        if selection != range {
            range = selection
            result = nil
        }

        await fetchLatest(in: database)
    }

    func fetch(in database: SeriesReader) async throws -> MetricDistribution<H> {
        let timestamp = now()
        let selection = range
        let current = selection.range(now: timestamp)
        let previous = selection.shifted(current)

        let query = MetricDistributionQuery(
            name: name,
            categories: H.categories,
            bucket: selection.bucket,
            range: previous.lowerBound..<min(current.upperBound, timestamp.startOfDay.addingDay())
        )

        let series = try await database.metricDistribution(matching: query)
        try Task.checkCancellation()
        guard selection == range else {
            throw CancellationError()
        }

        return MetricDistribution(series: series)
    }
}

protocol TelemetryHistogram: QuantileHistogram {
    static var telemetry: Telemetry.Export { get }
    static var categories: [String] { get }
}
