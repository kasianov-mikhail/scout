//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

package struct EventSeriesBatchQuery: SeriesQuery {
    package let names: Set<String>
    package let bucket: SeriesBucket
    package var range: Range<Date>

    package init(names: Set<String>, bucket: SeriesBucket, range: Range<Date>) {
        self.names = names
        self.bucket = bucket
        self.range = range
    }
}

extension SeriesReader {
    package func eventSeries(matching query: EventSeriesBatchQuery) async throws -> [MetricSeries] {
        try await withThrowingTaskGroup(of: [MetricSeries].self) { group in
            for name in query.names {
                group.addTask {
                    try await eventSeries(matching: EventSeriesQuery(name: name, bucket: query.bucket, range: query.range))
                }
            }

            var series: [MetricSeries] = []
            for try await result in group {
                series += result
            }
            return series
        }
    }
}
