//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import ScoutDB
import Testing

@testable import NativeConnector
@testable import Scout
@testable import Support

@Suite("Visit gap fold")
struct VisitGapFoldTests {
    @Test("Counts a device once per window from the gap to its previous visit")
    func countsUsersFromGaps() {
        let fold = VisitGapFold(
            gaps: dailyGaps(days: -29...10) + [
                SeriesPoint(group: "30", date: day(0, hour: 9), value: 2),
                SeriesPoint(group: "3", date: day(3, hour: 9), value: 1),
                SeriesPoint(group: "10", date: day(10, hour: 9), value: 1),
                SeriesPoint(group: "30", date: day(10, hour: 12), value: 1),
            ]
        )

        let points = fold.points(in: day(0)..<day(11))

        #expect(points.first.map(\.values) == [day(0).millisecondsSince1970, 3, 3, 3])
        #expect(points.first { $0.date == day(3).millisecondsSince1970 }?.values == [day(3).millisecondsSince1970, 2, 3, 3])
        #expect(points.first { $0.date == day(7).millisecondsSince1970 }?.values == [day(7).millisecondsSince1970, 1, 2, 3])
        #expect(points.last.map(\.values) == [day(10).millisecondsSince1970, 3, 3, 4])
    }

    @Test("Quiet days keep rolling counts until each window expires")
    func quietDays() {
        let fold = VisitGapFold(gaps: [SeriesPoint(group: "30", date: day(0), value: 1)])
        let points = fold.points(in: day(1)..<day(31))

        #expect(points.count == 29)
        #expect(points.first?.values == [day(1).millisecondsSince1970, 0, 1, 1])
        #expect(points.last?.values == [day(29).millisecondsSince1970, 0, 0, 1])
    }

    @Test("A missing previous visit cannot make a longer window smaller")
    func incompleteChain() {
        let fold = VisitGapFold(gaps: [SeriesPoint(group: "1", date: day(0), value: 2)])
        let points = fold.points(in: day(0)..<day(1, hour: 6))

        #expect(points.first?.values == [day(0).millisecondsSince1970, 2, 2, 2])
        #expect(points.last?.values == [day(1).millisecondsSince1970, 0, 2, 2])
    }
}

extension ActivityPoint {
    fileprivate var values: [Int64] {
        [date, Int64(dau), Int64(wau), Int64(mau)]
    }
}

private func dailyGaps(days: ClosedRange<Int>) -> [SeriesPoint] {
    days.map { SeriesPoint(group: $0 == days.lowerBound ? "30" : "1", date: day($0, hour: 1), value: 1) }
}

private func day(_ index: Int, hour: Int = 0) -> Date {
    TestDate.reference.addingTimeInterval(TimeInterval(index) * .day + TimeInterval(hour) * .hour)
}
