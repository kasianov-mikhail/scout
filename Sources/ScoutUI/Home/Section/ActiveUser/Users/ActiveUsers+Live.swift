//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

extension ActiveUsers {
    static var range: Range<Date> {
        let today = Date().startOfDay
        return today.addingDay(-29)..<today.addingDay()
    }

    init(activity: [ActivityPoint], sessions: [ChartPoint<Int>], devices: [Date: Int]) {
        let range = Self.range
        let start = range.lowerBound
        let end = range.upperBound.addingDay(-1)

        let dau = Array(activity.points(on: .daily).bucket(in: range, component: .day).reversed()).map(\.value)
        let sessionCounts = Array(sessions.bucket(in: range, component: .day).reversed()).map(\.value)
        let deviceSeries = (0..<30).map { devices[start.addingDay($0), default: 0] }

        self.init(
            metrics: [
                ActiveUsersMetric(kind: .dau, series: dau),
                ActiveUsersMetric(kind: .sessions, series: sessionCounts),
                ActiveUsersMetric(kind: .devices, series: deviceSeries),
            ],
            start: start,
            end: end,
            monthlyUsers: activity.max { $0.date < $1.date }?.mau ?? 0,
            medianSession: nil,
            newDevicesToday: false,
            devicesThisWeek: deviceSeries.suffix(7).reduce(0, +)
        )
    }
}
