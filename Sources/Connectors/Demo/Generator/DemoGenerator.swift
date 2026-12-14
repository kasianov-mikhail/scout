//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

package let demoScenarioVersion = 1

package func generateDemoRecords(in range: Range<Date>, layer: Int, startingAt origin: Date, story: DemoStory? = nil) -> [Record] {
    precondition(layer >= 1)
    precondition(origin == origin.startOfDay && origin <= range.lowerBound)

    guard !range.isEmpty else {
        return []
    }

    var records: [Record] = []
    let first = range.lowerBound.startOfDay
    let storyDay = range.upperBound.startOfDay.addingDay(-1)
    var day = max(origin, first.addingDay(1 - RetentionCohort.horizon))

    while day < range.upperBound {
        let dayStory = demoStory(story, day: day, storyDay: storyDay)
        let scenario = DemoScenario(day: day, layer: layer, story: dayStory)
        let incidents = DemoIncidents(scenario: scenario)
        let daily = scenario.releaseSamples(incidents: incidents)

        var cohort = scenario.records
        cohort.append(contentsOf: scenario.markers(incidents: incidents))
        cohort.append(contentsOf: incidents.records)
        cohort.append(contentsOf: DemoEvents(scenario: scenario).records)
        cohort.append(contentsOf: DemoNavigation(scenario: scenario).records)
        cohort.append(contentsOf: DemoConditions(scenario: scenario).records)
        cohort.append(
            contentsOf: daily.enumerated().map { index, sample in
                sample.record(id: "demo-daily-\(demoScenarioVersion)-\(layer)-\(day.millisecondsSince1970)-\(index)")
            }
        )

        records.append(contentsOf: cohort.filter { $0.demoDate.map(range.contains) == true })

        if day >= first {
            let metrics = DemoMetrics(day: day, layer: layer, outage: dayStory == .outage)
            records.append(
                contentsOf: metrics.samples.enumerated().compactMap { index, sample in
                    guard range.contains(sample.date) else {
                        return nil
                    }
                    return sample.record(id: "demo-metric-\(demoScenarioVersion)-\(layer)-\(day.millisecondsSince1970)-\(index)")
                }
            )
        }

        day = day.addingDay()
    }

    return records
}

private func demoStory(_ story: DemoStory?, day: Date, storyDay: Date) -> DemoStory? {
    if story == .calmDay, day >= storyDay.addingDay(-6) {
        return .calmDay
    }
    return day == storyDay ? story : nil
}

extension Record {
    var demoDate: Date? {
        self["date"] ?? self["start_date"]
    }
}
