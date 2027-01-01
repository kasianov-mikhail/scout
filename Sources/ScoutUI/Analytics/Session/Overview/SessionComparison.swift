//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct SessionComparison: View {
    let stats: SessionStatistics
    let day: Date

    var body: some View {
        let prior = day.addingDay(-7)
        let current = stats.metrics(on: day)
        let previous = stats.metrics(on: prior, previous: true)

        VStack(spacing: 0) {
            row(
                "METRIC",
                DateFormatter.monthDay.string(from: prior).uppercased(),
                DateFormatter.monthDay.string(from: day).uppercased(),
                "CHANGE",
                header: true
            )

            metric("Sessions", previous.sessions.map(Double.init), current.sessions.map(Double.init))
            Separator.dashed
            metric("Users", previous.users.map(Double.init), current.users.map(Double.init))
            Separator.dashed
            metric("Sessions / user", previous.average, current.average, digits: 1)
        }
    }

    private func metric(_ title: String, _ previous: Double?, _ current: Double?, digits: Int = 0) -> some View {
        let format = FloatingPointFormatStyle<Double>.number.locale(Locale(identifier: "en_US"))
            .precision(.fractionLength(digits))
        let change: String
        if let current, let previous, day != stats.today {
            let delta = current - previous
            let unchanged = abs(delta) < 0.5 / pow(10, Double(digits))
            change = unchanged ? "No change" : delta.formatted(format.sign(strategy: .always()))
        } else {
            change = "—"
        }

        return row(title, previous?.formatted(format) ?? "—", current?.formatted(format) ?? "—", change)
    }

    private func row(_ title: String, _ prior: String, _ current: String, _ change: String, header: Bool = false) -> some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / 370
            let unchangedUsers = title == "Users" && change == "No change"

            HStack(spacing: 0) {
                Text(verbatim: title)
                    .font(header ? .sansLabelCaps : .sansRow)
                    .foregroundStyle(header ? Color.textSecondary : .textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text(verbatim: prior)
                    .font(header ? .sansLabelCaps : .monoValue)
                    .foregroundStyle(Color.textSecondary)
                    .frame(width: 72 * scale, alignment: .trailing)

                Text(verbatim: current)
                    .font(header ? .sansLabelCaps : .monoRowStrong)
                    .foregroundStyle(header ? Color.textSession : .textPrimary)
                    .frame(width: 76 * scale, alignment: .trailing)

                Text(verbatim: change)
                    .font(header ? .sansLabelCaps : unchangedUsers ? .sansCaption : .monoValue)
                    .foregroundStyle(header || unchangedUsers ? Color.textSecondary : .textSession)
                    .frame(width: 102 * scale, alignment: .trailing)
            }
            .tracking(header ? 0.3 : 0)
            .lineLimit(1)
            .minimumScaleFactor(0.65)
            .frame(height: 40)
        }
        .frame(height: 40)
    }
}
