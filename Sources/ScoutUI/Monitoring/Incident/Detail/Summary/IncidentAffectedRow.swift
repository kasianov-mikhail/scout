//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct IncidentAffectedRow: View {
    let affected: IncidentAffected

    private var segments: [Segment] {
        affected.summarySegments
    }

    var body: some View {
        VStack(alignment: .leading, spacing: .space8) {
            HStack {
                Text(verbatim: affected.title)
                    .font(.sansRow)
                    .foregroundStyle(Color.textLink)

                Spacer()

                Text(verbatim: "\(affected.total)")
                    .font(.sansRow)
                    .monospacedDigit()
                    .foregroundStyle(Color.textMuted)
            }

            bar

            ViewThatFits(in: .horizontal) {
                legend(visible: segments.count)
                legend(visible: segments.count - 1)
                legend(visible: segments.count - 2)
                legend(visible: segments.count - 3)
                legend(visible: segments.count - 4)
            }
        }
        .frame(height: .rowDetailed)
    }

    private func legend(visible count: Int) -> some View {
        let visible = min(max(count, 1), segments.count)

        return HStack(spacing: .space12) {
            ForEach(segments.prefix(visible)) { segment in
                HStack(spacing: .space4) {
                    Circle()
                        .fill(segment.color)
                        .frame(width: 7, height: 7)

                    Text(verbatim: affected.label(for: segment))
                        .lineLimit(1)
                }
            }

            if segments.count > visible {
                Text(verbatim: "+\(segments.count - visible)")
            }
        }
        .font(.sansMicro)
        .foregroundStyle(Color.textMuted)
        .fixedSize(horizontal: true, vertical: false)
    }

    private var bar: some View {
        GeometryReader { proxy in
            let gaps = CGFloat(max(segments.count - 1, 0)) * 2
            let width = max(proxy.size.width - gaps, 0)
            let total = affected.total

            HStack(spacing: .space2) {
                ForEach(segments) { segment in
                    Rectangle()
                        .fill(segment.color)
                        .frame(width: width * CGFloat(segment.count) / CGFloat(max(total, 1)))
                }
            }
            .animation(.barResize, value: segments)
        }
        .frame(height: 8)
        .clipShape(RoundedRectangle(cornerRadius: .radiusBadge))
    }
}
