//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct PendingDayBar: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let position: Int

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { context in
            RoundedRectangle(cornerRadius: 1)
                .strokeBorder(Color.fillAccent, style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
                .opacity(reduceMotion ? 0.55 : opacity(at: context.date))
        }
        .frame(height: 36)
        .accessibilityLabel(Text(verbatim: "Adding test data"))
    }

    private func opacity(at date: Date) -> Double {
        let elapsed = date.timeIntervalSinceReferenceDate - Double(position) * 0.072
        let phase = elapsed.truncatingRemainder(dividingBy: 2)
        let pulse = max(0, 1 - abs(phase - 0.26) / 0.24)

        return 0.55 + 0.45 * (1 - cos(.pi * pulse)) / 2
    }
}
