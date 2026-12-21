//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import ScoutDB

struct VisitGapFold {
    private let gaps: [Date: [Int: Int]]

    init(gaps: [SeriesPoint]) {
        self.gaps = gaps.reduce(into: [:]) { days, point in
            let gap = Int(point.group) ?? VisitGapEntry.cap
            days[point.date.startOfDay, default: [:]][gap, default: 0] += Int(point.value)
        }
    }

    func points(in range: Range<Date>) -> [ActivityPoint] {
        range.days.compactMap(point)
    }

    private func point(day: Date) -> ActivityPoint? {
        // Missing earlier visits can leave a return without its first visit in a longer window.
        let dau = gaps[day]?.values.reduce(0, +) ?? 0
        let wau = users(day: day, window: 7)
        let mau = max(wau, users(day: day, window: 30))

        guard mau > 0 else {
            return nil
        }
        return ActivityPoint(date: day.millisecondsSince1970, dau: dau, wau: wau, mau: mau)
    }

    private func users(day: Date, window: Int) -> Int {
        (0..<window).reversed().reduce(0) { total, offset in
            let visits = gaps[day.addingDay(-offset)] ?? [:]
            let firstVisits = visits.filter { $0.key >= window - offset }.values.reduce(0, +)
            // Even with a broken chain, the window includes at least this day’s visitors.
            return max(total + firstVisits, visits.values.reduce(0, +))
        }
    }
}

extension Range<Date> {
    fileprivate var days: [Date] {
        Array(stride(from: lowerBound.startOfDay, to: upperBound, by: .day))
    }
}
