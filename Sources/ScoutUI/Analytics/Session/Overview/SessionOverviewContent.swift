//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct SessionOverviewContent: View {
    let stats: SessionStatistics
    let loading: Bool

    @Namespace private var zoom
    @State private var period = 7
    @State private var selectedDay: Date?

    var body: some View {
        let days = stats.days(period)
        let day = max(days[0], min(selectedDay ?? stats.today.addingDay(-1), stats.today))
        let counts = days.map { stats.totals[$0, default: 0] }
        let dates = days.map { $0 == stats.today ? "Today*" : DateFormatter.monthDay.string(from: $0) }
        let prior = day.addingDay(-7)

        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 20) {
                    ForEach([7, 30], id: \.self) { length in
                        Button {
                            period = length
                            selectedDay = max(stats.today.addingDay(1 - length), day)
                        } label: {
                            Text(verbatim: "\(length) days").font(.scoutHeadline)
                                .foregroundStyle(period == length ? Color.textPrimary : Color.textDisabled)
                                .id(period == length)
                        }
                    }
                }
                .buttonStyle(.solid)
                .transaction { transaction in
                    transaction.animation = nil
                    transaction.disablesAnimations = true
                }

                if loading {
                    SessionsPlaceholder(count: period).transition(.opacity)
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(verbatim: "\(counts.reduce(0, +).formatted(.count)) sessions · \(dates[0])–\(DateFormatter.monthDay.string(from: stats.today))")
                            .font(.scoutRow).padding(.bottom, 14)
                        SectionGap().padding(.horizontal, -.gutter)

                        SessionColumns(
                            values: counts,
                            labels: days.enumerated().map { index, date in
                                period == 7 && index > 0 && date != stats.today ? DateFormatter.day.string(from: date) : dates[index]
                            }, selection: days.firstIndex(of: day) ?? 0, partial: days.count - 1, hourly: false
                        ) { index in
                            selectedDay = days[index]
                        }
                        .padding(.top, 16)

                        Text(verbatim: "* Today is still in progress")
                            .font(.scoutFootnote).foregroundStyle(Color.textMuted).padding(.vertical, 12)
                        SectionGap().padding(.horizontal, -.gutter)
                        SectionHeader(title: "Compare days", showsSeparator: false) {
                            Text(verbatim: "\(stats.label(day)) vs \(stats.label(prior))").font(.scoutCaption)
                        }
                        SessionComparison(stats: stats, day: day)

                        Separator()
                        NavigationLink {
                            SessionDayView(stats: stats, day: day)
                                .zoomTransition("dayStatistics", in: zoom)
                        } label: {
                            Text(verbatim: "View day statistics").font(.scoutRowStrong)
                                .frame(maxWidth: .infinity, alignment: .leading).frame(height: 44)
                                .zoomSource("dayStatistics", in: zoom)
                        }
                    }
                    .transition(.opacity)
                }
            }
            .padding(.horizontal, .gutter)
        }
    }
}
