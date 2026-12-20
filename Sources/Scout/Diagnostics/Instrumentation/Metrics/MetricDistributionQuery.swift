//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

package struct MetricDistributionQuery: SeriesQuery {
    package let name: String
    package let categories: [String]
    package let bucket: SeriesBucket
    package var range: Range<Date>

    package init(name: String, categories: [String], bucket: SeriesBucket, range: Range<Date>) {
        self.name = name
        self.categories = categories
        self.bucket = bucket
        self.range = range
    }
}

extension SeriesReader {
    package func metricDistribution(matching query: MetricDistributionQuery) async throws -> [MetricSeries] {
        let series = try await metricSeries(
            matching: MetricSeriesQuery(name: query.name, values: .int, bucket: query.bucket, range: query.range)
        )

        return series.filter { item in
            item.name == query.name && item.category.map(query.categories.contains) == true
        }
    }
}
