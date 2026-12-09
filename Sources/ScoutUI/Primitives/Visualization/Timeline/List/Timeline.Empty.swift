//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

extension Timeline {
    struct Empty: View {
        var body: some View {
            VStack(spacing: 0) {
                previewRows

                message
                    .padding(.top, .space24)
                    .padding(.horizontal, .space24)
            }
        }

        private var previewRows: some View {
            VStack(spacing: 0) {
                SkeletonRowView(row: SkeletonRow(track: .milestone, width: 97, extraWidth: 40), delay: nil, showsSeparator: false)
                SkeletonRowView(row: SkeletonRow(track: .milestone, width: 102, extraWidth: 83), delay: nil, showsSeparator: false)
                SkeletonRowView(row: SkeletonRow(track: .fork, width: 50, extraWidth: 45), delay: nil, showsSeparator: false)
                SkeletonRowView(row: SkeletonRow(track: .event, width: 80, extraWidth: nil), delay: nil, showsSeparator: true)
                SkeletonRowView(row: SkeletonRow(track: .event, width: 109, extraWidth: nil), delay: nil, showsSeparator: true)
                SkeletonRowView(row: SkeletonRow(track: .event, width: 42, extraWidth: 41), delay: nil, showsSeparator: false)
            }
            .padding(.top, .space8)
            .mask {
                LinearGradient(
                    stops: [.init(color: .black, location: 0.12), .init(color: .clear, location: 1)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .accessibilityHidden(true)
        }

        private var message: some View {
            VStack(spacing: 0) {
                Image(systemName: "calendar.day.timeline.left")
                    .font(.book(size: 24))
                    .foregroundStyle(Color.textMuted)
                    .frame(width: 64, height: 64)
                    .background(Color.surfaceGrey, in: Circle())
                    .accessibilityHidden(true)

                Text(verbatim: "Nothing on the timeline yet")
                    .font(.scoutTitle)
                    .padding(.top, .space12)

                Text(verbatim: "App launches, sessions and crashes line up here as they happen.")
                    .font(.scoutRow)
                    .foregroundStyle(Color.textMuted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 333)
                    .padding(.top, .space4)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

#Preview("Empty") {
    NavigationStack {
        ScrollView {
            Timeline.Empty()
        }
        .navigationTitle(en: "Timeline")
        .inlineNavigationTitle()
    }
}
