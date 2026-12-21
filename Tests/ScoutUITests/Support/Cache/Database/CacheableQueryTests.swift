//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import Testing

@testable import ScoutUI

struct CacheableQueryTests {
    let range = Date(timeIntervalSince1970: 0)..<Date(timeIntervalSince1970: 1)

    @Test("Metric names and categories retain their boundaries")
    func metricBoundaries() {
        let first = MetricSeriesQuery(name: "a|b", category: "c", range: range)
        let second = MetricSeriesQuery(name: "a", category: "b|c", range: range)

        #expect(first.fingerprint != second.fingerprint)
    }

    @Test("Distribution categories retain embedded commas")
    func distributionCategories() {
        let one = MetricDistributionQuery(name: "duration", categories: ["a,b"], bucket: .hour, range: range)
        let two = MetricDistributionQuery(name: "duration", categories: ["a", "b"], bucket: .hour, range: range)

        #expect(one.fingerprint != two.fingerprint)
    }

    @Test("Metric series fingerprints spell out every metric dimension")
    func metricFingerprint() {
        let query = MetricSeriesQuery(
            name: "Session",
            category: "http_status",
            values: .int,
            bucket: .hour,
            reduce: .last,
            range: range
        )

        #expect(query.fingerprint == "metric|hour|7:Session11:http_status3:int4:last")
    }

    @Test("Lifecycle series fingerprints spell out the counter and the version split")
    func lifecycleFingerprint() {
        let query = LifecycleSeriesQuery(name: Session.recordType, bucket: .hour, byVersion: true, range: range)

        #expect(query.fingerprint == "lifecycle|hour|7:Session7:version")
    }

    @Test("Event keys ignore the range and distinguish absent and empty names")
    func eventNames() {
        let query = EventSeriesQuery(range: range)
        var shifted = query
        shifted.range = Date(timeIntervalSince1970: 5)..<Date(timeIntervalSince1970: 9)

        #expect(query.fingerprint != EventSeriesQuery(name: "", range: range).fingerprint)
        #expect(query.fingerprint == shifted.fingerprint)
    }
}
