//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

struct SessionStatistics {
    let now: Date
    let today: Date
    let hours: [Date: Int]
    let totals: [Date: Int]
    let users: [Date: Int]

    init(points: [ChartPoint<Int>], activity: [ActivityPoint], now: Date) {
        let start = now.startOfDay.addingDay(-36)
        let recent = points.filter { $0.date >= start && $0.date <= now }

        self.now = now
        self.today = now.startOfDay
        self.hours = Dictionary(recent.map { ($0.date.startOfHour, $0.value) }, uniquingKeysWith: +)
        self.totals = Dictionary(recent.map { ($0.date.startOfDay, $0.value) }, uniquingKeysWith: +)
        self.users = Dictionary(activity.map { (Date(millisecondsSince1970: $0.date).startOfDay, $0.dau) }, uniquingKeysWith: max)
    }

    func days(_ count: Int) -> [Date] {
        (1 - count...0).map { today.addingDay($0) }
    }

    func hourly(_ day: Date) -> [Int] {
        (0..<24).map { hours[day.addingTimeInterval(Double($0) * 3600), default: 0] }
    }

    func label(_ day: Date) -> String {
        day == today ? "Today" : DateFormatter.monthDay.string(from: day)
    }

    var currentHour: Int {
        Calendar.utc.component(.hour, from: now)
    }
}

extension SessionStatistics {
    // Align the four full weeks with the trailing seven days.
    func week(_ index: Int) -> [Date] {
        let end = today.addingDay((index - 4) * 7)
        return ((index == 0 ? -1 : -6)...0).map { end.addingDay($0) }
    }

    func selectedDay(week: Int, weekday: Int) -> Date {
        let dates = self.week(week)
        let slot = selectedSlot(week: week, weekday: weekday)
        return dates[slot - (7 - dates.count)]
    }

    func selectedSlot(week: Int, weekday: Int) -> Int {
        week == 0 ? max(5, weekday) : weekday
    }

    func metrics(on date: Date, previous: Bool = false) -> Metrics {
        let empty = totals.values.allSatisfy { $0 == 0 } && users.values.allSatisfy { $0 == 0 }
        let sessions = totals[date] ?? (empty || !previous ? 0 : nil)

        return Metrics(
            sessions: sessions,
            users: users[date] ?? (empty ? 0 : nil)
        )
    }

    struct Metrics {
        let sessions: Int?
        let users: Int?

        var average: Double? {
            guard let sessions, let users, users > 0 else {
                return nil
            }
            return Double(sessions) / Double(users)
        }
    }

    func periodLabel(_ count: Int) -> String {
        let start = today.addingDay(1 - count)
        let sameMonth = Calendar.utc.isDate(start, equalTo: today, toGranularity: .month)
        let end = (sameMonth ? DateFormatter.day : .monthDay).string(from: today)
        return "\(DateFormatter.monthDay.string(from: start))–\(end)"
    }
}
