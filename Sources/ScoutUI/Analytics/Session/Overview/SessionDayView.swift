//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct SessionDayView: View {
    let stats: SessionStatistics
    let day: Date
    @State private var selectedHour: Int?

    var body: some View {
        let hours = stats.hourly(day)
        let isToday = day == stats.today
        let peak = hours.firstIndex(of: hours.max() ?? 0) ?? 0
        let hour = selectedHour ?? (isToday ? stats.currentHour : peak)

        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: (isToday ? "Today, " : "") + DateFormatter(format: isToday ? "MMM d" : "EEE, MMM d").string(from: day))
                    .font(.scoutHeadline)
                Text(verbatim: "\(stats.totals[day, default: 0].formatted(.count)) sessions · \(stats.users[day, default: 0].formatted(.count)) active users")
                    .font(.scoutRow).padding(.bottom, 16)

                SectionGap().padding(.horizontal, -.gutter)
                weeklyChange(hours: hours, isToday: isToday)
                SectionGap().padding(.horizontal, -.gutter)
                SectionHeader(title: "Sessions by hour", showsSeparator: false) {
                    Text(verbatim: "UTC").font(.scoutCaption)
                }
                SessionColumns(values: hours, labels: (0..<24).map { String(format: "%02d:00", $0) }, selection: hour, partial: isToday ? stats.currentHour : nil, hourly: true) { index in
                    selectedHour = index
                }

                if isToday {
                    Text(verbatim: String(format: "%02d:00–%02d:00 is still in progress", stats.currentHour, stats.currentHour + 1))
                        .font(.scoutFootnote).foregroundStyle(Color.textMuted).padding(.top, 8)
                }
            }
            .padding(.horizontal, .gutter)
        }
        .navigationTitle(en: "Day statistics")
        .inlineNavigationTitle(divider: nil)
    }

    private func weeklyChange(hours: [Int], isToday: Bool) -> some View {
        let prior = day.addingDay(-7)
        let cutoff = isToday ? stats.currentHour : 24
        let current = hours.prefix(cutoff).reduce(0, +)
        let previous = stats.hourly(prior).prefix(cutoff).reduce(0, +)
        let available = stats.totals[prior] != nil && cutoff > 0
        let delta = current - previous

        return VStack(alignment: .leading, spacing: 0) {
            SectionHeader(title: "Weekly change") {
                Text(verbatim: isToday ? String(format: "Both days through %02d:00", cutoff) : "\(stats.label(day)) vs \(stats.label(prior))")
                    .font(.scoutCaption)
            }

            VStack(alignment: .leading, spacing: 4) {
                if available {
                    Text(verbatim: delta.formatted(.number.locale(Locale(identifier: "en_US")).sign(strategy: .always()))).font(.system(size: 38, weight: .bold, design: .rounded))
                } else {
                    EmptyBar(width: 88, height: 32)
                }
                SessionChangeDescription(delta: delta, previous: available ? previous : nil)
                    .font(.scoutRow).foregroundStyle(Color.textSecondary)
            }
            .frame(height: 88, alignment: .center)

            VStack(spacing: 6) {
                SessionComparisonBar(label: stats.label(prior), count: available ? previous : nil, maximum: max(current, previous), color: .lineSubtle)
                SessionComparisonBar(label: stats.label(day), count: current, maximum: max(current, previous), color: .fillSession)
            }
            .frame(height: 63, alignment: .top)
        }
    }
}

private struct SessionComparisonBar: View {
    let label: String
    let count: Int?
    let maximum: Int
    let color: Color

    var body: some View {
        HStack(spacing: 8) {
            Text(verbatim: label).frame(width: 48, alignment: .leading)
            GeometryReader { proxy in
                if let count {
                    RoundedRectangle(cornerRadius: 2).fill(color)
                        .frame(width: proxy.size.width * CGFloat(count) / CGFloat(max(maximum, 1)))
                } else {
                    EmptyBar(height: 12)
                }
            }
            .frame(height: 12)

            if let count {
                Text(verbatim: count.formatted(.count)).frame(minWidth: 48, alignment: .trailing)
            } else {
                EmptyBar(width: 48, height: 8)
            }
        }
        .font(.scoutCode)
    }
}

private struct SessionChangeDescription: View {
    let delta: Int
    let previous: Int?

    var body: some View {
        Text(verbatim: description)
    }

    private var description: String {
        guard let previous else {
            return "Comparison unavailable"
        }

        guard delta != 0 else {
            return "No change"
        }
        let direction = delta > 0 ? "more sessions" : "fewer sessions"
        guard previous > 0 else {
            return direction
        }
        let percent = (Double(delta) / Double(previous)).formatted(.percent.locale(Locale(identifier: "en_US")).precision(.fractionLength(1)).sign(strategy: .always()))
        return "\(direction) · \(percent)"
    }
}
