//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct SessionComparison: View {
    let stats: SessionStatistics
    let day: Date

    var body: some View {
        let prior = day.addingDay(-7)
        let count = stats.totals[day, default: 0]
        let users = stats.users[day, default: 0]
        let previous = day == stats.today ? nil : stats.totals[prior]
        let previousUsers = previous == nil ? nil : stats.users[prior]

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 5) {
                Circle().fill(Color.fillSession).frame(width: 7, height: 7)
                Text(verbatim: stats.label(day))
                Circle().fill(Color.lineSubtle).frame(width: 7, height: 7)
                Text(verbatim: stats.label(prior))
            }
            .font(.scoutMicro)

            SessionMetricPair(title: "Sessions", current: Double(count), previous: previous.map(Double.init), digits: 0)
            SessionMetricPair(title: "Users", current: Double(users), previous: previousUsers.map(Double.init), digits: 0)
            SessionMetricPair(title: "Sessions / user", current: users > 0 ? Double(count) / Double(users) : nil, previous: previousUsers.flatMap { $0 > 0 ? Double(previous ?? 0) / Double($0) : nil }, digits: 1)
        }
        .padding(.bottom, 16)
    }
}

private struct SessionMetricPair: View {
    let title: String
    let current: Double?
    let previous: Double?
    let digits: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(verbatim: title)
                Spacer()
                if let current, let previous {
                    let delta = current - previous
                    Text(verbatim: abs(delta) < 0.5 / pow(10, Double(digits)) ? "No change" : delta.formatted(.number.locale(Locale(identifier: "en_US")).precision(.fractionLength(digits)).sign(strategy: .always())))
                } else {
                    EmptyBar(width: 36, height: 8)
                }
            }
            .font(.scoutCaptionStrong)

            bar(current, color: .fillSession)
            bar(previous, color: .lineSubtle)
        }
        .frame(height: 54)
    }

    private func bar(_ value: Double?, color: Color) -> some View {
        GeometryReader { proxy in
            let maximum = max(current ?? 0, previous ?? 0, 1)
            if let value {
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 2).fill(color)
                        .frame(width: proxy.size.width * 0.52 * value / maximum, height: 8)
                    Text(verbatim: value.formatted(.number.locale(Locale(identifier: "en_US")).precision(.fractionLength(digits)))).font(.scoutMonoCaption)
                }
            } else {
                EmptyBar(width: proxy.size.width * 0.52, height: 8)
            }
        }
        .frame(height: 15)
    }
}
