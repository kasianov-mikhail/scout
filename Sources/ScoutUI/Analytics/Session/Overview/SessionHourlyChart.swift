//
// Copyright 2027 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct SessionHourlyChart: View {
    let hours: [Int]
    let day: Date

    var body: some View {
        let maximum = hours.max() ?? 0
        let peak = maximum > 0 ? hours.firstIndex(of: maximum) : nil

        VStack(spacing: 0) {
            HStack {
                Text(verbatim: hours.reduce(0, +).formatted(.count))
                    .font(.roundedNumberXL)

                Spacer()
                if let peak {
                    Text(verbatim: String(format: "Peak at %02d:00", peak))
                        .font(.sansRowStrong)
                        .foregroundStyle(Color.textSecondary)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .frame(height: 43.5)

            HStack(alignment: .bottom, spacing: 0) {
                ForEach(hours.indices, id: \.self) { hour in
                    needle(hour: hour, maximum: maximum, isPeak: peak == hour)
                }
            }
            .frame(height: 106, alignment: .bottom)
            .animation(.easeInOut(duration: 0.34), value: day)

            Separator()
            HStack(spacing: 0) {
                ForEach(0..<5, id: \.self) { index in
                    if index > 0 {
                        Spacer(minLength: 0)
                    }
                    Text(verbatim: String(format: "%02d:00", index * 6))
                        .frame(width: 50, alignment: index == 0 ? .leading : index == 4 ? .trailing : .center)
                }
            }
            .font(.monoCaption)
            .foregroundStyle(Color.textSecondary)
            .frame(height: 21, alignment: .bottom)
        }
    }

    private func needle(hour: Int, maximum: Int, isPeak: Bool) -> some View {
        let value = hours[hour]
        let empty = maximum == 0
        let diameter: CGFloat = isPeak ? 9 : 5
        // The design's 149 pt plot includes the time labels and space below them.
        let height = empty ? 149 * 0.618 - diameter : 74.5 * CGFloat(value) / CGFloat(maximum)
        let label = isPeak ? value.formatted(.count) : ""
        let inset = max(0, min(28, CGFloat(label.count) * 4) - 7)

        return VStack(spacing: 0) {
            Circle()
                .fill(empty ? Color.lineSeparator : .fillSession)
                .frame(width: diameter, height: diameter)
                .overlay(alignment: .top) {
                    Text(verbatim: label)
                        .font(.monoValueStrong)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .frame(width: 56, height: 16)
                        .contentTransition(.identity)
                        .offset(x: hour == 0 ? inset : hour == 23 ? -inset : 0, y: -21)
                }
                .offset(y: empty ? 0 : diameter / 2)
                .zIndex(1)

            SessionStem()
                .stroke(
                    empty ? Color.lineSeparator : isPeak ? .fillSession : .fillLevel,
                    style: StrokeStyle(lineWidth: isPeak ? 2 : 1, dash: empty ? [2, 4] : [])
                )
                .frame(height: height)
        }
        .frame(maxWidth: .infinity)
        .opacity(empty || value > 0 ? 1 : 0)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: String(format: "%02d:00", hour) + ", \(value) sessions"))
    }
}

private struct SessionStem: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        }
    }
}
