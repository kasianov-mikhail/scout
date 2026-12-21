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
        let groups = Dictionary(grouping: points) { IncidentKey(key: $0.group) }
        let tallies = groups.compactMap { key, points -> IncidentTally? in
            guard let key, let first = points.map(\.date).min() else {
                return nil
            }
            return IncidentTally(
                fingerprint: key.fingerprint,
                name: key.name,
                count: Int(points.reduce(0) { $0 + $1.value }),
                firstHour: first
            )
        }

        return IncidentIndex(tallies: tallies, unkeyed: nil, isPartial: groups[nil] != nil)
    }
}
