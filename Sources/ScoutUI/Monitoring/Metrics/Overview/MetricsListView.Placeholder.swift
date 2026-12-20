//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

extension MetricsListView {
    struct Placeholder: View {
        @Binding var range: MetricRange

        private static let nameWidths: [CGFloat] = [77, 56, 98, 42, 77, 56]

        var body: some View {
            LazyVStack(alignment: .leading, spacing: 0) {
                RangeStrip(selection: $range, ranges: MetricRange.allCases, title: \.title)
                    .padding(.horizontal, -.spaceGutter)

                SectionGap()
                    .padding(.top, .space12)
                    .padding(.horizontal, -.spaceGutter)

                grid
            }
            .padding(.horizontal, .spaceGutter)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "Loading"))
        }

        private var grid: some View {
            VStack(spacing: 0) {
                ForEach(0..<6, id: \.self) { row in
                    HStack(spacing: 0) {
                        tile(index: row * 2, isLeading: true)
                        tile(index: row * 2 + 1, isLeading: false)
                    }
                }
            }
        }

        private func tile(index: Int, isLeading: Bool) -> some View {
            let delay = Double(index / 2) * 0.08
            let nameWidth = Self.nameWidths[index % Self.nameWidths.count]

            return MetricTileLayout(isLeading: isLeading) {
                SkeletonBar(width: nameWidth, height: 9, delay: delay)
                    .matchingLineHeight(.monoValue)

                HStack(spacing: .space6) {
                    SkeletonBar(width: 74, height: 20, delay: delay)
                        .matchingLineHeight(.roundedNumberM)
                    SkeletonBar(width: 28, height: 6, delay: delay)
                        .matchingLineHeight(.sansMicro)
                }

                SkeletonBar(height: 28, delay: delay, cornerRadius: .radiusBadge, fill: .surfaceGrey)
            }
        }
    }
}

#Preview("Metrics loading") {
    NavigationStack {
        ScrollView {
            MetricsListView.Placeholder(range: .constant(.today))
        }
        .scrollIndicators(.hidden)
        .navigationTitle(en: "Metrics")
        .inlineNavigationTitle(divider: nil)
    }
}
