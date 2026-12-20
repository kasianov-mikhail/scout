//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct SkeletonRowView: View {
    let row: SkeletonRow
    let delay: Double?
    let showsSeparator: Bool

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topLeading) {
                marker

                bars
            }
            .frame(height: height)

            if showsSeparator {
                Separator(color: .surfaceSkeleton)
                    .padding(.leading, 72)
                    .padding(.trailing, .spaceGutter)
            }
        }
        .background(alignment: .topLeading) {
            rails
        }
        .accessibilityHidden(true)
    }

    var height: CGFloat {
        switch row.track {
        case .milestone, .event:
            .rowRegular
        case .fork, .merge, .gap:
            .rowCompact
        }
    }

    @ViewBuilder
    private var marker: some View {
        switch row.track {
        case .milestone:
            ZStack {
                Circle()
                    .fill(Color.surface)
                    .frame(width: 26, height: 26)

                SkeletonBar(width: 20, height: 20, delay: delay, cornerRadius: delay == nil ? .radiusRound : .radiusBlock, fill: Color.surfaceSkeleton)
            }
            .offset(x: 11, y: height / 2 - 13)
        case .event:
            ZStack {
                SkeletonBar(width: 12, height: 12, delay: delay, cornerRadius: .radiusBadge, fill: Color.surfaceSkeleton)

                Circle()
                    .fill(Color.surface)
                    .frame(width: 8, height: 8)
            }
            .offset(x: 42, y: height / 2 - 6)
        case .fork, .merge, .gap:
            EmptyView()
        }
    }

    private var bars: some View {
        HStack(spacing: .space8) {
            SkeletonBar(
                width: row.width,
                height: row.track == .event ? 12 : row.track == .milestone ? 11 : 9,
                delay: delay,
                fill: Color.surfaceSkeleton
            )

            if let extraWidth = row.extraWidth {
                SkeletonBar(width: extraWidth, height: 9, delay: delay, fill: Color.surfaceSkeleton)
            }

            Spacer(minLength: 8)

            if !row.track.isCompact {
                SkeletonBar(
                    width: row.track == .event ? 58 : 36,
                    height: 9,
                    delay: delay,
                    fill: Color.surfaceSkeleton
                )
            }
        }
        .padding(.leading, 72)
        .padding(.trailing, .spaceGutter)
        .frame(height: height)
    }
}
