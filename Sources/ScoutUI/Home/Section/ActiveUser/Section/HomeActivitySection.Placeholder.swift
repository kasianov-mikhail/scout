//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

extension HomeActivitySection {
    struct Placeholder: View {
        var now = Date()

        var body: some View {
            let end = now.startOfDay

            return Section {
                Header(title: "Activity")
                Separator()
            } content: {
                ReadoutTabStrip(
                    values: HomeActivitySelection.allCases,
                    isSelected: { _ in false },
                    isLoading: true,
                    spacing: 0,
                    onSelect: nil
                ) { kind, _ in
                    metric(kind: kind)
                }

                SkeletonBar(height: 72, delay: 0.56, fill: .surfaceGrey)
                    .padding(.top, .space12)

                HomeActivityAxis(start: end.addingDay(-29), end: end)

                stickiness
                    .padding(.top, .space10)
            }
        }

        private var stickiness: some View {
            HStack(spacing: .space4) {
                Text(verbatim: "Stickiness")
                    .font(.scoutCaption)
                    .foregroundStyle(Color.textMuted)
                    .lineLimit(1)

                SkeletonBar(width: 28, height: 8, delay: 0.64)
                SkeletonBar(height: 8, delay: 0.64)
                    .frame(maxWidth: 140)
            }
        }

        private func metric(kind: HomeActivitySelection) -> some View {
            VStack(alignment: .leading, spacing: .space2) {
                Text(verbatim: kind.title.uppercased())
                    .font(.scoutCaptionStrong)
                    .foregroundStyle(Color.textMuted)

                SkeletonBar(width: 74, height: 17, delay: 0.4)
                    .frame(height: 34)

                SkeletonBar(width: 46, height: 8, delay: 0.48)
                    .matchingLineHeight(.scoutCaption)
            }
            .padding(.bottom, .space10)
        }
    }
}
