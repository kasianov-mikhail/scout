//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct SessionSkeletonChip: Identifiable {
    let id: Int
    let width: CGFloat
}

extension SessionSkeletonChip {
    static let samples = [
        SessionSkeletonChip(id: 0, width: 96),
        SessionSkeletonChip(id: 1, width: 56),
        SessionSkeletonChip(id: 2, width: 40),
        SessionSkeletonChip(id: 3, width: 74),
        SessionSkeletonChip(id: 4, width: 64),
    ]
}

struct SessionSkeletonRow {
    enum Kind {
        case start
        case screen
        case event
        case gap
        case end
    }

    let kind: Kind
    let width: CGFloat
    let extraWidth: CGFloat?

    var height: CGFloat {
        switch kind {
        case .screen, .event:
            .rowRegular
        case .start, .gap, .end:
            .rowCompact
        }
    }

    var titleHeight: CGFloat {
        switch kind {
        case .start, .event, .end:
            9
        case .screen:
            11
        case .gap:
            8
        }
    }
}

extension SessionSkeletonRow {
    static let samples = [
        SessionSkeletonRow(kind: .start, width: 92, extraWidth: 120),
        SessionSkeletonRow(kind: .screen, width: 99, extraWidth: 46),
        SessionSkeletonRow(kind: .event, width: 136, extraWidth: nil),
        SessionSkeletonRow(kind: .event, width: 64, extraWidth: nil),
        SessionSkeletonRow(kind: .screen, width: 72, extraWidth: 46),
        SessionSkeletonRow(kind: .event, width: 136, extraWidth: nil),
        SessionSkeletonRow(kind: .event, width: 64, extraWidth: nil),
        SessionSkeletonRow(kind: .screen, width: 126, extraWidth: 46),
        SessionSkeletonRow(kind: .gap, width: 65, extraWidth: nil),
        SessionSkeletonRow(kind: .event, width: 136, extraWidth: nil),
        SessionSkeletonRow(kind: .event, width: 64, extraWidth: nil),
        SessionSkeletonRow(kind: .screen, width: 54, extraWidth: 46),
        SessionSkeletonRow(kind: .gap, width: 57, extraWidth: nil),
        SessionSkeletonRow(kind: .event, width: 136, extraWidth: nil),
        SessionSkeletonRow(kind: .event, width: 64, extraWidth: nil),
        SessionSkeletonRow(kind: .screen, width: 99, extraWidth: 46),
        SessionSkeletonRow(kind: .end, width: 136, extraWidth: nil),
    ]
}

struct SessionSkeletonRowView: View {
    let row: SessionSkeletonRow
    let delay: Double

    var body: some View {
        ZStack(alignment: .topLeading) {
            Canvas { context, size in
                var path = Path()
                path.move(to: CGPoint(x: 24, y: row.kind == .start ? size.height / 2 : 0))
                path.addLine(to: CGPoint(x: 24, y: row.kind == .end ? size.height / 2 : size.height))

                context.stroke(path, with: .color(Color.timelineTrack), style: StrokeStyle(lineWidth: 2, dash: row.kind == .gap ? [2, 2] : []))
            }

            marker

            HStack(spacing: .space8) {
                SkeletonBar(height: row.titleHeight, delay: delay)
                    .frame(maxWidth: row.width)

                if let extraWidth = row.extraWidth {
                    SkeletonBar(height: 9, delay: delay)
                        .frame(maxWidth: extraWidth)
                }

                Spacer(minLength: 8)

                if row.kind != .gap {
                    SkeletonBar(width: 36, height: 9, delay: delay)
                }
            }
            .padding(.leading, 56)
            .padding(.trailing, .gutter)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: row.height)
        .padding(.top, row.kind == .start ? .space8 : 0)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var marker: some View {
        switch row.kind {
        case .start, .end:
            Circle()
                .fill(Color.timelineTrack)
                .frame(width: 6, height: 6)
                .offset(x: 21, y: row.height / 2 - 3)
        case .screen:
            ZStack {
                RoundedRectangle(cornerRadius: .radiusBadge)
                    .fill(Color.timelineBackground)
                    .frame(width: 26, height: 26)
                RoundedRectangle(cornerRadius: .radiusBadge)
                    .fill(Color.timelineTrack)
                    .frame(width: 20, height: 20)
            }
            .offset(x: 11, y: row.height / 2 - 13)
        case .event:
            Circle()
                .strokeBorder(Color.timelineTrack, lineWidth: 2)
                .background(Circle().fill(Color.timelineBackground))
                .frame(width: 12, height: 12)
                .offset(x: 18, y: row.height / 2 - 6)
        case .gap:
            EmptyView()
        }
    }
}
