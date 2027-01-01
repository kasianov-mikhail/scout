//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import XCTest

@testable import ScoutUI

final class SessionStatisticsTests: XCTestCase {
    func testWeeksCoverPeriodAndKeepWeekdayWhenAvailable() {
        let today = Date(timeIntervalSince1970: 0)
        let stats = SessionStatistics(points: [], activity: [], now: today)

        XCTAssertEqual((0..<5).flatMap(stats.week), stats.days(30))
        XCTAssertEqual(stats.week(4), stats.days(7))
        XCTAssertEqual(stats.periodLabel(30), "Dec 3–Jan 1")

        XCTAssertEqual(stats.selectedDay(week: 4, weekday: 5), today.addingDay(-1))
        XCTAssertEqual(stats.selectedDay(week: 3, weekday: 5), today.addingDay(-8))
        XCTAssertEqual(stats.selectedDay(week: 0, weekday: 6), today.addingDay(-28))
        XCTAssertEqual(stats.selectedDay(week: 0, weekday: 1), today.addingDay(-29))
    }

    func testMissingHistoryIsNotAZeroComparison() {
        let today = Date(timeIntervalSince1970: 0)
        let points = [ChartPoint(date: today, value: 8), ChartPoint(date: today.addingDay(-1), value: 0)]
        let stats = SessionStatistics(points: points, activity: [], now: today)

        XCTAssertNil(stats.metrics(on: today.addingDay(-7), previous: true).sessions)
        XCTAssertNil(stats.metrics(on: today).users)
        XCTAssertEqual(stats.metrics(on: today.addingDay(-1), previous: true).sessions, 0)

        let empty = SessionStatistics(points: [], activity: [], now: today).metrics(on: today)
        XCTAssertEqual(empty.sessions, 0)
        XCTAssertEqual(empty.users, 0)
        XCTAssertNil(empty.average)
    }

    func testKeepsPriorWeekForOldestVisibleDayAndExcludesFuturePoints() {
        let today = Date(timeIntervalSince1970: 0).addingDay(100)
        let now = today.addingTimeInterval(6600)
        let oldest = today.addingDay(-36)
        let points = [
            ChartPoint(date: oldest.addingDay(-1), value: 100),
            ChartPoint(date: oldest, value: 9),
            ChartPoint(date: today, value: 7),
            ChartPoint(date: today.addingTimeInterval(3600), value: 5),
            ChartPoint(date: today.addingTimeInterval(7200), value: 200),
        ]

        let stats = SessionStatistics(points: points, activity: [], now: now)
        XCTAssertEqual(stats.days(30).first?.addingDay(-7), oldest)
        XCTAssertEqual(stats.totals[oldest], 9)
        XCTAssertNil(stats.totals[oldest.addingDay(-1)])

        XCTAssertEqual(stats.currentHour, 1)
        XCTAssertEqual(stats.totals[today], 12)
        XCTAssertEqual(stats.hourly(today).prefix(stats.currentHour).reduce(0, +), 7)
        XCTAssertEqual(stats.hourly(today).count, 24)
    }
}
