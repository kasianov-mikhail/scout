//
// Copyright 2027 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

extension SessionCalendar {
    var weeks: some View {
        HStack(spacing: 0) {
            ForEach(0..<5, id: \.self) { index in
                let dates = stats.week(index)
                let start = DateFormatter.day.string(from: dates[0])
                let end = DateFormatter.day.string(from: dates[dates.count - 1])

                Button {
                    targetWeek = index
                } label: {
                    Text(verbatim: "\(start)–\(end)")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .frame(height: .sizeTouchTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.solid)
                .accessibilityAddTraits(index == targetWeek ? .isSelected : [])
            }
        }
        .overlay {
            GeometryReader { proxy in
                Capsule()
                    .fill(Color.fillSession)
                    .frame(width: 28, height: 2.5)
                    .position(x: proxy.size.width * (CGFloat(targetWeek) + 0.5) / 5, y: 36.25)
                    .animation(.easeOut(duration: 0.25), value: targetWeek)
            }
            .allowsHitTesting(false)
        }
    }
}
