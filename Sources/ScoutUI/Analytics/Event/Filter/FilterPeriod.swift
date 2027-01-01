//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

enum FilterPeriod: Hashable, Identifiable {
    case any
    case today
    case week
    case month
    case custom(Range<Date>)

    static let presets = [FilterPeriod.any, .today, .week, .month]

    var id: Self { self }

    var title: String {
        switch self {
        case .any:
            "Any"
        case .today:
            "Today"
        case .week:
            "7 days"
        case .month:
            "30 days"
        case .custom:
            "Custom"
        }
    }

    init(dates: Range<Date>?, today: Date) {
        guard let dates else {
            self = .any
            return
        }
        self = FilterPeriod.presets.first { $0.dates(today: today) == dates } ?? .custom(dates)
    }

    func dates(today: Date) -> Range<Date>? {
        let end = today.startOfDay.addingDay()

        return switch self {
        case .any:
            nil
        case .today:
            end.addingDay(-1)..<end
        case .week:
            end.addingDay(-7)..<end
        case .month:
            end.addingDay(-30)..<end
        case .custom(let dates):
            dates
        }
    }
}
