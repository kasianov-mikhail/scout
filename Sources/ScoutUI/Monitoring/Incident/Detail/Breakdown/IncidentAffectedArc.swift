//
// Copyright 2027 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct IncidentAffectedArc: View {
    private struct Band: Identifiable {
        let id: Segment.ID
        let color: Color
        let start: Double
        let end: Double
    }

    private struct Slice: Shape {
        let start: Double
        let end: Double
        var inset: CGFloat

        var animatableData: CGFloat {
            get { inset }
            set { inset = newValue }
        }

        func path(in rect: CGRect) -> Path {
            let center = CGPoint(x: rect.midX, y: rect.maxY)
            let radius = min(rect.width / 2, rect.height)
            let inner = radius * 0.65
            let outer = max(inner, radius - inset)

            var path = Path()
            path.addArc(
                center: center,
                radius: outer,
                startAngle: .radians(start),
                endAngle: .radians(end),
                clockwise: false
            )

            path.addArc(
                center: center,
                radius: inner,
                startAngle: .radians(end),
                endAngle: .radians(start),
                clockwise: true
            )

            path.closeSubpath()
            return path
        }
    }

    let segments: [Segment]
    let selectedID: Segment.ID?

    var body: some View {
        ZStack {
            ForEach(bands) { band in
                let selected = band.id == selectedID
                let opacity = selectedID == nil || selected ? 1.0 : 0.30

                Slice(start: band.start, end: band.end, inset: selected ? 0 : .space8)
                    .fill(band.color)
                    .opacity(opacity)
            }
        }
        .aspectRatio(2, contentMode: .fit)
        .frame(maxWidth: 344)
        .accessibilityHidden(true)
    }

    private var bands: [Band] {
        let total = segments.total
        guard total > 0 else {
            return []
        }

        var start = Double.pi

        return segments.enumerated().map { index, segment in
            let sweep = Double(segment.count) / Double(total) * .pi
            let end = start + sweep
            let gap = min(0.010, sweep / 5)
            let lower = start + (index == 0 ? 0 : gap)
            let upper = end - (index == segments.count - 1 ? 0 : gap)
            start = end
            return Band(id: segment.id, color: segment.color, start: lower, end: upper)
        }
    }
}
