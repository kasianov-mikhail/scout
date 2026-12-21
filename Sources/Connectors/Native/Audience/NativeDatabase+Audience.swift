//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import ScoutDB

extension NativeDatabase: AudienceReader {
    func activity(in range: Range<Date>) async throws -> [ActivityPoint] {
        let store = try await resolve()
        let gaps = try await store.query(VisitGapEntry.recordType).series(
            metric: .sum,
            group: "gap",
            range: range.lowerBound.addingDay(-29).startOfDay..<range.upperBound
        )
        return VisitGapFold(gaps: gaps).points(in: range)
    }

    func retention(in range: Range<Date>) async throws -> [RetentionCohort] {
        let store = try await resolve()

        let marks = try await store.query(RetentionMarkEntry.recordType).series(
            metric: .sum,
            group: CatalogEntry.retentionKey,
            range: range
        )

        return [RetentionCohort](tallies: marks.compactMap(RetentionTally.init), now: Date())
    }
}

extension SeriesPoint {
    var hasGroup: Bool {
        !group.isEmpty
    }
}
