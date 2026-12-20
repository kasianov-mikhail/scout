//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct TimelineRow: View {
    let entry: TimelineEntry

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topLeading) {
                marker

                content
            }
            .frame(height: entry.height)
            .background {
                if entry.isFocused {
                    GeometryReader { geometry in
                        Color.clear.preference(key: AnchorFrameKey.self, value: geometry.frame(in: .global))
                    }
                }
            }

            if entry.showsSeparator {
                Separator(color: .lineSubtle)
                    .padding(.leading, 72)
                    .padding(.trailing, .spaceGutter)
            }
        }
        .background(alignment: .topLeading) {
            TimelineRails(entry: entry)
        }
        .background {
            if let tint = entry.tint {
                tint
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var content: some View {
        HStack(spacing: .space8) {
            entry.title

            if let subtitle = entry.subtitle {
                subtitle
                    .layoutPriority(-1)
            }

            if let chip = entry.chip {
                Text(verbatim: chip)
                    .font(.sansBadge)
                    .foregroundStyle(entry.kind == .crash || entry.kind == .hang ? Color.textOnStatus : Color.textOnFill)
                    .lineLimit(1)
                    .badgeStyle(fill: chipColor)
            }

            Spacer(minLength: 8)

            if let time = entry.time {
                Text(verbatim: time)
                    .font(.monoValue)
                    .foregroundStyle(Color.textSecondary)
                    .layoutPriority(1)
            }
        }
        .padding(.leading, 72)
        .padding(.trailing, .spaceGutter)
        .frame(height: entry.height)
    }

    private var chipColor: Color {
        if entry.kind.incident == .crash {
            return .fillDangerStrong
        }
        return entry.kind.incident?.color ?? .fillAccent
    }
}

#Preview("Rows") {
    VStack(spacing: 0) {
        ForEach(TimelineEntry.samples) { entry in
            TimelineRow(entry: entry)
        }
    }
}
