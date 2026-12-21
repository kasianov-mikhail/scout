//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

struct MetricTileRequest {
    let database: SeriesReader
    let timestamp: Date
    let range: MetricRange

    @MainActor
    func execute() async throws -> MetricTileBuilder {
        let metricRange = range.range(now: timestamp)
        let bucket = range.bucket

        async let intSeries = database.metricSeries(
            matching: MetricSeriesQuery(
                values: .int,
                bucket: bucket,
                reduce: .sum,
                range: metricRange
            )
        )

        async let floatingSeries = database.metricSeries(
            matching: MetricSeriesQuery(
                category: Telemetry.Export.floatingCounter.rawValue,
                values: .double,
                bucket: bucket,
                reduce: .sum,
                range: metricRange
            )
        )

        async let meterSeries = database.metricSeries(
            matching: MetricSeriesQuery(
                category: Telemetry.Export.meter.rawValue,
                values: .double,
                bucket: bucket,
                reduce: .last,
                range: metricRange
            )
        )

        return try await MetricTileBuilder(
            intSeries: intSeries,
            floatingSeries: floatingSeries,
            meterSeries: meterSeries,
            range: range,
            now: timestamp
        )
    }
}
