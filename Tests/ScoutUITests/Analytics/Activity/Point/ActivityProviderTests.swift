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

@MainActor
struct ActivityProviderTests {
    @Test("Activity and Sessions share 37 days and refresh only the mutable tail")
    func recentActivity() async throws {
        let today = Date().startOfDay
        let start = today.addingDay(-36)
        let end = today.addingDay()
        let base = SpyDatabase()
        let database = CachingDatabase(base: base, scope: "test", cache: try makeRecordCache(), now: { today }, types: [])

        base.points = [
            ActivityPoint(date: start.addingDay(-1).millisecondsSince1970, dau: 1, wau: 2, mau: 3),
            ActivityPoint(date: start.millisecondsSince1970, dau: 4, wau: 5, mau: 6),
            ActivityPoint(date: today.addingDay(-30).millisecondsSince1970, dau: 7, wau: 8, mau: 9),
            ActivityPoint(date: today.addingDay(-29).millisecondsSince1970, dau: 10, wau: 11, mau: 12),
            ActivityPoint(date: today.millisecondsSince1970, dau: 13, wau: 14, mau: 15),
        ]

        let provider = ActivityProvider()
        await provider.fetchIfNeeded(in: database)
        let points = try #require(try provider.result?.get())
        let stats = SessionStatistics(points: [ChartPoint(date: start, value: 8)], activity: points, now: today)
        let oldest = try #require(stats.days(30).first)
        #expect(stats.users[oldest.addingDay(-7)] == 4)
        #expect(stats.users[oldest] == 10)

        let monthly = ActivitySeries(points: points, metric: .monthly, now: today)
        #expect(monthly.rows.last?.metric.previous == 9)
        #expect(monthly.rows.last?.metric.value == 12)
        #expect(monthly.summary(period: .monthly).value == 15)
        await provider.fetchIfNeeded(in: database)
        #expect(base.activityRanges == [start..<end])

        base.points.removeLast()
        base.points.append(ActivityPoint(date: today.millisecondsSince1970, dau: 14, wau: 15, mau: 16))
        await provider.fetchAgain(in: database)
        let refreshed = try #require(try provider.result?.get())
        #expect(refreshed.map(\.mau) == [6, 9, 12, 16])
        #expect(base.activityRanges == [start..<end, today.startOfWeek.addingWeek(-1)..<end])
    }

    @Test("Only an empty recent window needs the last MAU from the rest of the original history", arguments: [false, true])
    func quietPeriod(hasHistory: Bool) async throws {
        let today = Date().startOfDay
        let history = today.trailingYear
        let start = today.addingDay(-36)
        let base = SpyDatabase()
        let database = CachingDatabase(base: base, scope: "test", cache: try makeRecordCache(), now: { today }, types: [])

        base.points = [ActivityPoint(date: history.lowerBound.addingDay(-1).millisecondsSince1970, dau: 1, wau: 2, mau: 3)]
        if hasHistory {
            base.points.append(ActivityPoint(date: start.addingDay(-1).millisecondsSince1970, dau: 0, wau: 0, mau: 2))
            base.points.append(ActivityPoint(date: history.lowerBound.millisecondsSince1970, dau: 3, wau: 5, mau: 8))
        }

        for _ in 0..<2 {
            let points = try await ActivityProvider().fetch(in: database)
            #expect(points.map(\.mau) == (hasHistory ? [2] : []))
            #expect(ActivitySeries(points: points, metric: .monthly, now: today).maximum == 0)
        }

        #expect(base.activityRanges == [start..<history.upperBound, history.lowerBound..<start, today.startOfWeek.addingWeek(-1)..<history.upperBound])
    }

    @Test("Returns the native series from a Scout server unchanged")
    func fetchUsesServerSeries() async throws {
        let database = ServerStub(activity: [
            ActivityPoint(date: ms(2026, 6, 10), dau: 2, wau: 2, mau: 2),
            ActivityPoint(date: ms(2026, 6, 11), dau: 1, wau: 3, mau: 2),
            ActivityPoint(date: ms(2026, 7, 1), dau: 0, wau: 0, mau: 5),
        ])

        let provider = ActivityProvider()
        await provider.fetchIfNeeded(in: database)
        let series = try #require(try provider.result?.get())

        let daily = series.points(on: .daily).sorted()
        let weekly = series.points(on: .weekly).sorted()
        let monthly = series.points(on: .monthly).sorted()

        // Zero-activity days never become points.
        #expect(daily.map(\.value) == [2, 1])
        #expect(weekly.map(\.value) == [2, 3])
        #expect(monthly.map(\.value) == [2, 2, 5])

        // Millisecond timestamps resolve back to the original dates.
        #expect(daily.first?.date == date(2026, 6, 10))
        #expect(monthly.last?.date == date(2026, 7, 1))
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        Date(year: year, month: month, day: day)
    }

    private func ms(_ year: Int, _ month: Int, _ day: Int) -> Int64 {
        Int64((date(year, month, day).timeIntervalSince1970 * 1000).rounded())
    }
}
