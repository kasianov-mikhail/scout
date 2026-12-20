//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

private let releaseSubtitleWidths: [CGFloat] = [154, 155, 154, 150, 141]

extension ReleaseHealthView {
    struct Placeholder: View {
        var body: some View {
            LazyVStack(alignment: .leading, spacing: 0) {
                header

                ForEach(releaseSubtitleWidths.indices, id: \.self) { index in
                    row(index: index)
                }
            }
            .padding(.horizontal, .spaceGutter)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "Loading"))
        }

        private var header: some View {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: .space8) {
                    SkeletonBar(width: 171, height: 18, delay: 0.08)
                        .matchingLineHeight(.roundedNumberL)

                    Text(verbatim: "of sessions")
                        .font(.sansCaption)
                        .foregroundStyle(Color.textMuted)
                }

                SkeletonBar(height: 32, delay: 0.08, fill: .surfaceGrey)
                    .padding(.top, .space12)

                AdoptionLegend(squareSize: 8, squareColor: nil)
                    .padding(.top, .space8)
            }
            .padding(.top, .space12)
            .bottomSpacing(.space12, separator: Separator())
        }

        private func row(index: Int) -> some View {
            let delay = 0.16 + Double(index) * 0.08

            return VStack(spacing: 0) {
                HStack(spacing: .space12) {
                    Circle()
                        .inset(by: 1.5)
                        .stroke(Color.surfaceGrey, lineWidth: 3)
                        .frame(width: 30, height: 30)

                    VStack(alignment: .leading, spacing: .space2) {
                        SkeletonBar(width: 46, height: 12, delay: delay)
                            .frame(height: 20)

                        SkeletonBar(width: releaseSubtitleWidths[index], height: 9, delay: delay)
                            .frame(height: 15)
                    }

                    Spacer(minLength: 0)

                    VStack(alignment: .trailing, spacing: .space2) {
                        SkeletonBar(width: 56, height: 11, delay: delay)
                            .frame(height: 18, alignment: .trailing)

                        SkeletonBar(width: 46, height: 7, delay: delay)
                            .frame(height: 14, alignment: .trailing)
                    }
                }
                .frame(height: .rowChart)

                if index < releaseSubtitleWidths.count - 1 {
                    Separator.dashed
                }
            }
        }
    }
}

#Preview("Releases loading") {
    NavigationStack {
        ScrollView {
            ReleaseHealthView.Placeholder()
        }
        .scrollIndicators(.hidden)
        .navigationTitle(en: "Releases")
        .inlineNavigationTitle(divider: nil)
    }
}
