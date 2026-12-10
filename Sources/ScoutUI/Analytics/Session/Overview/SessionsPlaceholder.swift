//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct SessionsPlaceholder: View {
    let count: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SkeletonBar(width: 174, height: 11, delay: 0)
                .frame(height: 44, alignment: .topLeading)
            SectionGap().padding(.horizontal, -.gutter)

            HStack(alignment: .bottom, spacing: count == 7 ? 8 : 2) {
                ForEach(0..<count, id: \.self) { index in
                    SkeletonBar(height: CGFloat([58, 76, 67, 96, 85, 71, 58][index % 7]), delay: 0.02 * Double(index))
                }
            }
            .frame(height: 128, alignment: .bottom)

            SkeletonBar(width: 128, height: 8, delay: 0.1).frame(height: 48)
            SectionGap().padding(.horizontal, -.gutter)
            SectionHeader(title: "Compare days", showsSeparator: false) {
                SkeletonBar(width: 88, height: 8, delay: 0.1)
            }
            SkeletonBar(width: 76, height: 8, delay: 0.1).frame(height: 22)

            ForEach(["Sessions", "Users", "Sessions / user"], id: \.self) { title in
                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: title).font(.scoutCaptionStrong)
                    SkeletonBar(width: 172, height: 8, delay: 0.15)
                    SkeletonBar(width: 150, height: 8, delay: 0.2)
                }
                .frame(height: 64)
            }

            Separator()
            SkeletonBar(width: 128, height: 8, delay: 0.2).frame(height: 44)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Loading sessions"))
    }
}
