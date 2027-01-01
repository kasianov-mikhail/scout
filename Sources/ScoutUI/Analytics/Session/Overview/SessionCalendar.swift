//
// Copyright 2027 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct SessionCalendar: View {
    let stats: SessionStatistics
    let expanded: Bool
    @Binding var week: Int
    @Binding var weekday: Int

    @State var targetWeek = 4
    @Environment(\.developmentPendingDays) var pendingDays

    var body: some View {
        let shift: CGFloat = expanded ? 32 : 0

        ZStack(alignment: .topLeading) {
            weeks
                .offset(y: shift - 32)
                .opacity(expanded ? 1 : 0)
                .allowsHitTesting(expanded)
                .accessibilityHidden(!expanded)

            days
                .compositingGroup()
                .offset(y: shift + 12)

            Text(verbatim: "* Today is still in progress")
                .font(.sansMicro)
                .foregroundStyle(Color.textMuted)
                .padding(.leading, .space4)
                .offset(y: shift + 115)
                .opacity(expanded ? 0 : 1)
                .accessibilityHidden(expanded)
        }
        .frame(height: 142, alignment: .top)
        .clipped()
        .padding(.horizontal, .space12)
        .animation(.easeOut(duration: 0.3), value: expanded)
        .onChange(of: expanded) { _ in
            targetWeek = 4
        }
        .task(id: targetWeek) { [targetWeek] in
            guard expanded, targetWeek != week else {
                return
            }

            do {
                try await Task.sleep(for: .milliseconds(125))
            } catch {
                return
            }

            if !Task.isCancelled {
                week = targetWeek
            }
        }
    }
}
