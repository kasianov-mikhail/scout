//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

package enum DemoGenerator {
    package static let version = 1

    /// Generates the records dated in a half-open interval for a single layer.
    ///
    /// Keep the same UTC start of day for the life of a dataset to retain its links.
    package static func records(in range: Range<Date>, layer: Int, startingAt origin: Date) -> [Record] {
        precondition(layer >= 1)
        precondition(origin == origin.startOfDay && origin <= range.lowerBound)
        guard !range.isEmpty else { return [] }

        var records: [Record] = []
        let first = range.lowerBound.startOfDay
        var day = max(origin, first.addingDay(1 - RetentionCohort.horizon))
        while day < range.upperBound {
            let scenario = DemoScenario(day: day, layer: layer)
            let incidents = DemoIncidents(scenario: scenario)
            let daily = DemoReleases(scenario: scenario, incidents: incidents)
            let cohort =
                scenario.records + scenario.markers(incidents: incidents)
                + incidents.records + DemoEvents(scenario: scenario).records
                + DemoNavigation(scenario: scenario).records + DemoConditions(scenario: scenario).records
                + daily.samples.enumerated().map { index, sample in
                    sample.record(id: "demo-daily-\(version)-\(layer)-\(day.millisecondsSince1970)-\(index)")
                }
            records += cohort.filter { $0.demoDate.map(range.contains) == true }

            if day >= first {
                let metrics = DemoMetrics(day: day, layer: layer)
                records += metrics.samples.enumerated().compactMap { index, sample in
                    guard range.contains(sample.date) else { return nil }
                    return sample.record(id: "demo-metric-\(version)-\(layer)-\(day.millisecondsSince1970)-\(index)")
                }
            }
            day = day.addingDay()
        }
        return records
    }
}

extension Record {
    var demoDate: Date? {
        self["date"] ?? self["start_date"]
    }
}
