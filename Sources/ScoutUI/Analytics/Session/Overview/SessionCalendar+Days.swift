//
// Copyright 2027 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

extension SessionCalendar {
    var days: some View {
        let dates = stats.week(week)
        let counts = dates.map { stats.totals[$0, default: 0] }
        let peak = counts.max() ?? 0
        let pending = DevelopmentDataFill.positions(days: dates, values: counts, pending: pendingDays)
        let first = 7 - dates.count
        let selected = stats.selectedSlot(week: week, weekday: weekday)

        return HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { slot in
                if slot < first {
                    Color.clear
                } else {
                    let index = slot - first
                    let date = dates[index]
                    let count = counts[index]

                    Button {
                        weekday = slot
                    } label: {
                        VStack(spacing: .space4) {
                            Text(verbatim: label(date))
                                .font(.sansMicro)
                                .foregroundStyle(Color.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)

                            Text(verbatim: DateFormatter.day.string(from: date))
                                .font(.roundedNumberS)
                                .foregroundStyle(!expanded && selected == slot ? Color.textSession : .textPrimary)

                            bar(count: count, peak: peak, selected: selected == slot, pending: pending[index])
                                .frame(height: 28, alignment: .bottom)
                                .padding(.horizontal, .space8)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.solid)
                    .accessibilityLabel(Text(verbatim: "\(stats.label(date)), \(count) sessions"))
                    .accessibilityValue(Text(verbatim: pending[index] == nil ? "" : "Adding test data"))
                    .accessibilityAddTraits(selected == slot ? .isSelected : [])
                }
            }
        }
        .contentTransition(.identity)
        .animation(nil, value: week)
        .frame(height: 92)
        .background {
            GeometryReader { proxy in
                let width = proxy.size.width / 7
                RoundedRectangle(cornerRadius: .radiusBadge)
                    .fill(Color.surfaceSelected)
                    .frame(width: width)
                    .offset(x: width * CGFloat(selected))
            }
        }
        .animation(.easeOut(duration: 0.22), value: selected)
    }

    private func label(_ date: Date) -> String {
        if date == stats.today {
            return expanded ? "Today" : "Today*"
        }
        return DateFormatter.weekdayShort.string(from: date)
    }

    @ViewBuilder
    private func bar(count: Int, peak: Int, selected: Bool, pending: Int?) -> some View {
        let shape = RoundedRectangle(cornerRadius: .radiusBar)

        if let pending {
            PendingDayBar(position: pending)
                .scaleEffect(x: 1, y: 28 / 36)
        } else if peak == 0 {
            shape.strokeBorder(Color.lineSubtle, style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
        } else {
            shape.fill(selected ? Color.fillSession : .lineSubtle)
                .frame(height: 28 * CGFloat(count) / CGFloat(peak))
        }
    }
}
