//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

private let deviceLastSeenWidths: [CGFloat] = [74, 64, 88, 52]

extension ModelDetailView {
    struct Placeholder: View {
        @Binding var range: IncidentRange
        @Binding var sort: ModelDeviceSort

        var body: some View {
            LazyVStack(alignment: .leading, spacing: 0) {
                RangeStrip(selection: $range, ranges: IncidentRange.allCases, title: \.title)

                SkeletonBar(width: 194, height: 9, delay: 0.08)
                    .matchingLineHeight(.sansRow)
                    .padding(.top, .space4)
                    .padding(.bottom, .space12)
                    .padding(.horizontal, .spaceGutter)

                Section(rowEdges: .bottom) {
                    Header(title: "OS Versions")
                    Separator()
                } content: {
                    SkeletonBar(height: 10, delay: 0.24, cornerRadius: .radiusBadge, fill: Color.surfaceGrey)
                        .padding(.bottom, .space6)

                    ForEach(0..<2, id: \.self) { index in
                        osRow(index: index, showsDivider: index < 1)
                    }
                }

                Section(rowEdges: .vertical) {
                    Header(title: "Devices")
                } content: {
                    ModelDeviceHeader(sort: $sort, isLoading: true)

                    ForEach(0..<11, id: \.self) { index in
                        deviceRow(index: index, isLast: index == 10)
                    }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(verbatim: "Loading"))
        }

        private func osRow(index: Int, showsDivider: Bool) -> some View {
            let delay = 0.32 + Double(index) * 0.08
            let width: CGFloat = index == 0 ? 77 : 56

            return VStack(spacing: 0) {
                HStack(spacing: .space8) {
                    RoundedRectangle(cornerRadius: .radiusBar)
                        .fill(Color.surfaceSkeleton)
                        .frame(width: 8, height: 8)
                        .frame(width: 14, alignment: .leading)

                    SkeletonBar(width: width, height: 9, delay: delay)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    SkeletonBar(width: 28, height: 9, delay: delay)
                        .frame(width: 72, alignment: .trailing)

                    SkeletonBar(width: 28, height: 9, delay: delay)
                        .frame(width: 56, alignment: .trailing)
                }
                .frame(height: .rowCompact)

                if showsDivider {
                    Separator.dashed
                }
            }
        }

        private func deviceRow(index: Int, isLast: Bool) -> some View {
            let delay = 0.64 + Double(index) * 0.08

            return VStack(spacing: 0) {
                ModelDeviceColumns {
                    SkeletonBar(width: deviceLastSeenWidths[index % deviceLastSeenWidths.count], height: 9, delay: delay)
                } sessions: {
                    SkeletonBar(width: 46, height: 9, delay: delay)
                        .padding(.leading, .space4)
                } os: {
                    SkeletonBar(width: 28, height: 9, delay: delay)
                } crashes: {
                    SkeletonBar(width: 28, height: 9, delay: delay)
                }
                .frame(height: .rowRegular)

                if !isLast {
                    Separator.dashed
                }
            }
        }
    }
}
