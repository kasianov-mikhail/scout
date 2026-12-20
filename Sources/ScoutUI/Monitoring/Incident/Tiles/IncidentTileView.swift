//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct IncidentTileView<Element: Incident>: View {
    enum Side {
        case leading
        case trailing
    }

    let tile: IncidentTile<Element>
    let side: Side

    var body: some View {
        VStack(alignment: .leading, spacing: .space6) {
            headline
                .padding(.bottom, tile.isVersion ? .space4 : 0)

            if tile.isVersion {
                Text(verbatim: tile.name)
                    .font(.monoValue)
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                Text(verbatim: tile.subtitle)
                    .font(.monoCaption)
                    .foregroundStyle(Color.textMuted)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(verbatim: tile.name)
                    .font(.monoValue)
                    .foregroundStyle(Color.textPrimary)
                    .fadingLine(width: .space12)

                Text(verbatim: tile.subtitle)
                    .font(.monoCaption)
                    .foregroundStyle(Color.textMuted)
                    .fadingLine(width: .space12)
            }

            bars
                .padding(.top, .space4)
        }
        .padding(.top, tile.isVersion ? .space12 : .space16)
        .padding(.bottom, .space12)
        .padding(.leading, side == .trailing ? .space12 : 0)
        .padding(.trailing, side == .leading ? .space12 : 0)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var headline: some View {
        HStack(alignment: .firstTextBaseline, spacing: .space8) {
            Text(verbatim: "\(tile.count)\(tile.isPartial ? "+" : "")")
                .font(.roundedNumberXL)
                .foregroundStyle(tile.isAccented ? Element.kind.textColor : Color.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .fixedSize(horizontal: false, vertical: true)
                .frame(height: 34, alignment: .leading)

            if let change = tile.changeLabel {
                Text(verbatim: change)
                    .font(.sansCaptionStrong)
                    .foregroundStyle(tile.isAccented ? Element.kind.textColor : Color.textMuted)
                    .lineLimit(1)
            }
        }
    }

    private var bars: some View {
        let values = tile.bars
        let maxValue = max(values.max() ?? 0, 1)

        return HStack(alignment: .bottom, spacing: .space2) {
            ForEach(Array(values.enumerated()), id: \.offset) { index, value in
                barShape
                    .fill(fill(value: value, isLast: index == values.count - 1))
                    .frame(maxWidth: .infinity)
                    .frame(height: barHeight(value: value, maxValue: maxValue))
            }
        }
        .frame(height: 28, alignment: .bottom)
        .accessibilityHidden(true)
    }

    private var barShape: AnyShape {
        if #available(iOS 17.0, macOS 14.0, *) {
            AnyShape(UnevenRoundedRectangle(topLeadingRadius: 1.5, topTrailingRadius: 1.5))
        } else {
            AnyShape(RoundedRectangle(cornerRadius: .radiusBar))
        }
    }

    private func barHeight(value: Int, maxValue: Int) -> CGFloat {
        guard value > 0 else {
            return 2
        }
        return max(2, 28 * CGFloat(value) / CGFloat(maxValue))
    }

    private func fill(value: Int, isLast: Bool) -> Color {
        if isLast, value > 0, tile.todayCount > 0 {
            return Element.kind.color
        }
        if value == 0 {
            return Color.surfaceBarIdle
        }
        return Color.fillLevel.opacity(tile.isVersion ? 0.35 : 0.2)
    }
}

#Preview {
    ScrollView {
        LazyVStack(alignment: .leading, spacing: 0) {
            IncidentGrid(count: IncidentTile<Crash>.samples.count) { index in
                IncidentTileView(
                    tile: IncidentTile<Crash>.samples[index],
                    side: index.isMultiple(of: 2) ? .leading : .trailing
                )
            }
        }
        .padding(.horizontal, .spaceGutter)
    }
    .scrollIndicators(.hidden)
    .navigationTitle(en: "Crashes")
}
