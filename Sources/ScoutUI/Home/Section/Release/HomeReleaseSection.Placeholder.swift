//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

extension HomeReleaseSection {
    struct Placeholder: View {
        var body: some View {
            Section(title: "Releases", bottomGap: .space10) {
                SkeletonBar(width: 120, height: 15, delay: 0.96)
                    .frame(height: 28)
                    .padding(.top, 14)

                SkeletonBar(height: 24, delay: 1.04, fill: .surfaceGrey)
                    .padding(.top, .space10)

                AdoptionLegend(squareSize: 7, squareColor: .surfaceBarIdle, dashed: true)
                    .padding(.top, .space8)

                SkeletonBar(width: 194, height: 8, delay: 1.12)
                    .matchingLineHeight(.scoutCaption)
                    .padding(.top, .space10)
                    .padding(.bottom, .space6)
            }
        }
    }
}
