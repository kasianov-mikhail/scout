//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

private struct IncidentTileSkeleton {
    let count: CGFloat
    let change: CGFloat
    let name: CGFloat

    static let tiles = [
        Self(count: 37, change: 27, name: 129),
        Self(count: 22, change: 17, name: 173),
        Self(count: 22, change: 18, name: 113),
        Self(count: 22, change: 27, name: 173),
        Self(count: 21, change: 15, name: 161),
        Self(count: 17, change: 27, name: 57),
    ]
}

extension IncidentList {
    struct Placeholder: View {
        var range: Binding<IncidentRange>?

        private var isVersion: Bool {
            range == nil
        }

        var body: some View {
            LazyVStack(alignment: .leading, spacing: 0) {
                if let range {
                    RangeStrip(selection: range, ranges: IncidentRange.allCases, title: \.title)
                        .padding(.horizontal, -.spaceGutter)
                }

                SkeletonBar(width: 160, height: 9, delay: 0)
                    .matchingLineHeight(.sansRow)
                    .padding(.top, isVersion ? .space12 : .space4)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if isVersion {
                    Separator()
                        .padding(.top, .space12)
                } else {
                    SummaryDivider()
                }

                IncidentGrid(count: IncidentTileSkeleton.tiles.count) { index in
                    tile(index: index)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: "Loading"))

                if isVersion {
                    Separator()
                }
            }
            .padding(.horizontal, .spaceGutter)
        }

        private func tile(index: Int) -> some View {
            let delay = Double(index / 2) * 0.08
            let tile = IncidentTileSkeleton.tiles[index]
            let isLeading = index.isMultiple(of: 2)

            return VStack(alignment: .leading, spacing: .space6) {
                HStack(alignment: .bottom, spacing: .space8) {
                    SkeletonBar(width: tile.count, height: 24, delay: delay)
                        .padding(.bottom, .space4)
                    if !isVersion {
                        SkeletonBar(width: tile.change, height: 10, delay: delay)
                    }
                }
                .frame(height: 34, alignment: .bottom)
                .padding(.bottom, isVersion ? .space4 : 0)

                incidentSkeletonLine(font: .monoValue, width: tile.name, height: 9, delay: delay)
                incidentSkeletonLine(font: .monoCaption, width: 120, height: 8, delay: delay)
                    .padding(.bottom, isVersion ? 13 : 0)
                SkeletonBar(height: 28, delay: delay, cornerRadius: .radiusBar, fill: .surfaceGrey)
                    .padding(.top, .space4)
            }
            .padding(.top, isVersion ? .space12 : .space16)
            .padding(.bottom, .space12)
            .padding(.leading, isLeading ? 0 : .space12)
            .padding(.trailing, isLeading ? .space12 : 0)
        }
    }
}

private func incidentSkeletonLine(font: Font, width: CGFloat, height: CGFloat, delay: Double) -> some View {
    Text(verbatim: " ")
        .font(font)
        .hidden()
        .frame(maxWidth: width, alignment: .leading)
        .overlay(alignment: .leading) {
            SkeletonBar(height: height, delay: delay)
        }
}

#Preview("Crashes loading") {
    NavigationStack {
        ScrollView {
            IncidentList<Crash, EmptyView, EmptyView>.Placeholder(range: .constant(.week))
        }
        .scrollIndicators(.hidden)
        .navigationTitle(en: "Crashes")
        .inlineNavigationTitle(divider: nil)
    }
}
