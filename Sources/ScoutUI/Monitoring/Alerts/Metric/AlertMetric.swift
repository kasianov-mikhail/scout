//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Charts
import Foundation
import Scout

enum AlertMetric: Hashable, Codable {
    case eventCount(name: String)
    case crashFreeSessions
}

extension AlertMetric {
    var eventName: String? {
        switch self {
        case .eventCount(let name):
            name
        case .crashFreeSessions:
            nil
        }
    }

    func values(in database: SeriesReader, range: Range<Date>) async throws -> [Double] {
        switch self {
        case .eventCount(let name):
            return try await database.eventSeries(
                matching: EventSeriesQuery(name: name, bucket: .hour, range: range)
            )
            .flatMap { $0.chartPoints() as [ChartPoint<Int>] }
            .bucket(in: range, component: .hour)
            .reversed()
            .map { Double($0.value) }

        case .crashFreeSessions:
            let points = try await StabilityPoints(database: database, range: range)

            return points.values(range: range, component: .hour)
        }
    }
}
