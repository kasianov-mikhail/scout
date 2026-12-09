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
@testable import Support

struct RetentionOverviewTests {
    private let now = Date(year: 2026, month: 11, day: 1)

    private func cohorts(day7: [Double?]) -> [RetentionCohort] {
        day7.enumerated().map { index, rate in
            RetentionCohort(
                id: now.addingDay(-7 * index),
                size: 100 + index * 10,
                retention: [1, 0.4, 0.3, rate, nil, nil],
                segments: []
            )
        }
    }

    private func cohorts(day30: [Double?]) -> [RetentionCohort] {
        day30.enumerated().map { index, rate in
            RetentionCohort(
                id: now.addingDay(-7 * index),
                size: 100 + index * 10,
                retention: [1, 0.4, 0.3, 0.2, nil, rate],
                segments: []
            )
        }
    }

    @Test("Keeps the eight newest weeks and the eight before them")
    func windows() {
        let overview = RetentionOverview(cohorts: cohorts(day7: [Double?](repeating: 0.2, count: 20)))

        #expect(overview.weeks.count == 8)
        #expect(overview.weeks.first?.id == now)
        #expect(overview.weeks.last?.id == now.addingDay(-49))
        #expect(overview.previousWeeks.count == 8)
        #expect(overview.previousWeeks.first?.id == now.addingDay(-56))
    }

    @Test("The hero counts the people kept on the selected day")
    func kept() {
        let overview = RetentionOverview(cohorts: cohorts(day7: [Double?](repeating: 0.2, count: 8)))

        #expect(overview.kept(day: .day7) == 216)
        #expect(overview.keptLabel(day: .day7) == "216")
    }

    @Test("The average weighs weeks by their installs")
    func average() {
        let overview = RetentionOverview(cohorts: cohorts(day7: [Double?](repeating: 0.2, count: 8)))

        #expect(abs((overview.average(day: .day7) ?? 0) - 0.2) < 0.0001)
        #expect(overview.metric(day: .day7).rateLabel == "20%")
    }

    @Test("The delta compares the two eight-week windows in points")
    func delta() {
        let rates: [Double?] = [Double?](repeating: 0.2, count: 8) + [Double?](repeating: 0.1, count: 8)
        let overview = RetentionOverview(cohorts: cohorts(day7: rates))
        let metric = overview.metric(day: .day7)

        #expect(metric.points == 10)
        #expect(metric.pointsLabel == "+10 pt")
        #expect(metric.isRising)
    }

    @Test("A drop reads with a minus sign")
    func drop() {
        let rates: [Double?] = [Double?](repeating: 0.1, count: 8) + [Double?](repeating: 0.2, count: 8)
        let overview = RetentionOverview(cohorts: cohorts(day7: rates))
        let metric = overview.metric(day: .day7)

        #expect(metric.pointsLabel == "−10 pt")
        #expect(!metric.isRising)
    }

    @Test("No earlier window leaves the delta empty")
    func noPrevious() {
        let overview = RetentionOverview(cohorts: cohorts(day7: [Double?](repeating: 0.2, count: 8)))
        let metric = overview.metric(day: .day7)

        #expect(metric.points == nil)
        #expect(metric.pointsLabel == "—")
    }

    @Test("A day with no matured week reads as empty")
    func emptyDay() {
        let overview = RetentionOverview(cohorts: cohorts(day7: [Double?](repeating: 0.2, count: 8)))
        let metric = overview.metric(day: .day30)

        #expect(metric.rate == nil)
        #expect(metric.rateLabel == "—")
    }

    @Test("A day with no matured week leaves the delta empty")
    func emptyDayDelta() {
        let overview = RetentionOverview(cohorts: cohorts(day7: [Double?](repeating: 0.2, count: 16)))
        let metric = overview.metric(day: .day30)

        #expect(overview.maturedCount(day: .day30) == 0)
        #expect(metric.points == nil)
        #expect(metric.pointsLabel == "—")
    }

    @Test("The hero and the delta use only the matured weeks of the window")
    func maturedWindow() {
        let pending: [Double?] = [nil, nil, nil, nil]
        let matured: [Double?] = [Double?](repeating: 0.2, count: 4)
        let previous: [Double?] = [Double?](repeating: 0.1, count: 4) + [Double?](repeating: 0.4, count: 4)
        let overview = RetentionOverview(cohorts: cohorts(day30: pending + matured + previous))
        let metric = overview.metric(day: .day30)

        #expect(overview.maturedCount(day: .day30) == 4)
        #expect(overview.kept(day: .day30) == 124)
        #expect(metric.points == 10)
        #expect(metric.pointsLabel == "+10 pt")
    }

    @Test("Uses the oldest visible week to estimate the first pending result")
    func firstPendingDate() {
        let overview = RetentionOverview(cohorts: cohorts(day7: [nil, nil]))

        #expect(overview.firstPendingDate(day: .day7, now: now) == now.addingDay(7))
    }

    @Test("Omits the estimate for absent, overdue and mature cohorts")
    func noPendingDate() {
        let empty = RetentionOverview(cohorts: [])
        let overdue = RetentionOverview(cohorts: cohorts(day7: [nil, nil, nil]))
        let mature = RetentionOverview(cohorts: cohorts(day7: [nil, 0]))

        #expect(empty.firstPendingDate(day: .day7, now: now) == nil)
        #expect(overdue.firstPendingDate(day: .day7, now: now) == nil)
        #expect(mature.firstPendingDate(day: .day7, now: now) == nil)
    }

    @Test("The widest bar is the largest install count in the window")
    func maxInstalls() {
        let overview = RetentionOverview(cohorts: cohorts(day7: [Double?](repeating: 0.2, count: 10)))

        #expect(overview.maxInstalls == 170)
    }
}
