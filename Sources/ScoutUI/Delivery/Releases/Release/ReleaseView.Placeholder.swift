//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

extension ReleaseView {
    struct Placeholder: View {
        let version: String

        var body: some View {
            LazyVStack(alignment: .leading, spacing: 0) {
                hero
                    .padding(.horizontal, -16)

                grid
                    .padding(.horizontal, -16)

                footer
            }
            .padding(.horizontal, .gutter)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "Loading"))
        }

        private var hero: some View {
            HStack(spacing: .space16) {
                VStack(alignment: .leading, spacing: .space6) {
                    Text(verbatim: version)
                        .font(.scoutNumberXL)
                        .tracking(-0.5)

                    SkeletonBar(width: 194, height: 9, delay: 0.08)
                        .matchingLineHeight(.scoutRow)
                    SkeletonBar(width: 171, height: 9, delay: 0.08)
                        .matchingLineHeight(.scoutRow)
                }

                Spacer(minLength: 0)

                badge
            }
            .padding(.top, .space12)
            .padding(.horizontal, .gutter)
            .padding(.bottom, .space16)
            .background(Color.surfaceGrey)
            .overlay(alignment: .bottom) {
                Separator(color: .lineGap)
            }
        }

        private var badge: some View {
            VStack(spacing: .space2) {
                SkeletonBar(width: 46, height: 6, delay: 0.08)
                    .frame(height: 12)
                SkeletonBar(width: 28, height: 9, delay: 0.08)
                    .frame(height: 16)
            }
            .frame(width: 76, height: 76)
            .overlay {
                Circle()
                    .strokeBorder(Color.surfaceBarIdle, style: StrokeStyle(lineWidth: 2, dash: [4, 3]))
            }
            .rotationEffect(.degrees(-12))
        }

        private var grid: some View {
            let kinds = ReleaseTileValue.Kind.allCases

            return VStack(spacing: 0) {
                ForEach(0..<(kinds.count / 2), id: \.self) { row in
                    HStack(spacing: 0) {
                        cell(kind: kinds[row * 2], delay: 0.16 + Double(row) * 0.08, isLeading: true)
                        cell(kind: kinds[row * 2 + 1], delay: 0.16 + Double(row) * 0.08, isLeading: false)
                    }
                }
            }
            .padding(.horizontal, .gutter)
        }

        private func cell(kind: ReleaseTileValue.Kind, delay: Double, isLeading: Bool) -> some View {
            let layout = ReleaseTilePlaceholderLayout(kind: kind)

            return VStack(alignment: .leading, spacing: .space6) {
                Text(verbatim: kind.title)
                    .font(.scoutCaption)
                    .foregroundStyle(Color.textMuted)

                SkeletonBar(width: layout.valueWidth, height: layout.valueHeight, delay: delay)
                    .matchingLineHeight(.scoutNumberM)
                SkeletonBar(height: layout.chartHeight, delay: delay, cornerRadius: .radiusBadge, fill: .surfaceGrey)
                    .frame(height: 24)

                SkeletonBar(width: layout.footerWidth, height: 6, delay: delay)
                    .matchingLineHeight(.scoutFootnote)
            }
            .releaseGridCell(isLeading: isLeading)
        }

        private var footer: some View {
            HStack(spacing: .space8) {
                Text(verbatim: "Hang rate")
                    .font(.scoutRow)

                Spacer()

                SkeletonBar(width: 113, height: 9, delay: 0.56)
            }
            .frame(height: .rowRegular)
        }
    }
}

private struct ReleaseTilePlaceholderLayout {
    let kind: ReleaseTileValue.Kind

    var valueWidth: CGFloat {
        switch kind {
        case .crashFree:
            89
        case .adoption:
            52
        case .crashes:
            28
        case .hangs, .resources:
            16
        case .exits, .peakMemory:
            72
        case .launchTime:
            85
        }
    }

    var valueHeight: CGFloat {
        kind == .crashFree || kind == .adoption ? 16 : 14
    }

    var chartHeight: CGFloat {
        switch kind {
        case .crashFree, .adoption, .exits:
            6
        case .crashes, .hangs, .resources, .launchTime, .peakMemory:
            24
        }
    }

    var footerWidth: CGFloat {
        switch kind {
        case .crashFree:
            78
        case .adoption:
            87
        case .crashes, .hangs:
            42
        case .resources:
            129
        case .exits:
            114
        case .launchTime, .peakMemory:
            126
        }
    }
}

#Preview("Release loading") {
    NavigationStack {
        ScrollView {
            ReleaseView.Placeholder(version: "3.2.0")
        }
        .scrollIndicators(.hidden)
        .navigationTitle(en: "Release")
        .inlineNavigationTitle(divider: nil)
    }
}
