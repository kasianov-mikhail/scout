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
        HStack(spacing: 0) {
            entry.title

            if let subtitle = entry.subtitle {
                subtitle
                    .padding(.leading, .space6)
                    .layoutPriority(-1)
            }

            if let chip = entry.chip {
                Text(verbatim: chip)
                    .font(.sansBadge)
                    .foregroundStyle(entry.kind == .crash || entry.kind == .hang ? Color.textOnStatus : Color.textOnFill)
                    .fixedSize()
                    .badgeStyle(fill: chipColor)
                    .padding(.leading, .space8)
            }

            if let time = entry.time {
                Spacer(minLength: .space8)

                Text(verbatim: time)
                    .font(.monoValue)
                    .foregroundStyle(Color.textSecondary)
                    .fixedSize()
            }
        }
        .padding(.leading, 72)
        .padding(.trailing, .spaceGutter)
        .frame(maxWidth: .infinity, alignment: .leading)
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
