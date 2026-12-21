//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import ScoutDB

extension NativeDatabase: IncidentReader {
    func incidentIndex(recordType: String, in range: Range<Date>) async throws -> IncidentIndex? {
        let points = try await resolve()
            .query(recordType)
            .series(metric: .sum, group: CatalogEntry.incidentKey, range: range)

        // Older writers can leave gaps anywhere in the series. Keep every keyed hour.
        var hourlyCounts: [String: [Date: Int]] = [:]
        var names: [String: String] = [:]
        var isPartial = false
        for point in points {
            if let key = IncidentKey(key: point.group) {
                names[key.fingerprint] = key.name
                hourlyCounts[key.fingerprint, default: [:]][point.date, default: 0] += Int(point.value)
            } else {
                isPartial = true
            }
        }

        let tallies = hourlyCounts.compactMap { fingerprint, hours -> IncidentTally? in
            guard let first = hours.keys.min() else {
                return nil
            }

            return IncidentTally(
                fingerprint: fingerprint,
                name: names[fingerprint] ?? "",
                count: hours.values.reduce(0, +),
                firstHour: first
            )
        }

        return IncidentIndex(tallies: tallies, unkeyed: nil, isPartial: isPartial, hourlyCounts: hourlyCounts)
    }
}
