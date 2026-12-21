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
            Section {
                HStack(alignment: .bottom, spacing: count == 7 ? .space8 : .space2) {
                    ForEach(0..<count, id: \.self) { index in
                        SkeletonBar(height: CGFloat([58, 76, 67, 96, 85, 71, 58][index % 7]), delay: 0.02 * Double(index))
                    }
                }
                .frame(height: 128, alignment: .bottom)

                SkeletonBar(width: 128, height: 8, delay: 0.1)
                    .matchingLineHeight(.monoCaption)
                    .padding(.top, .space4)

                SkeletonBar(width: 128, height: 8, delay: 0.1)
                    .matchingLineHeight(.sansMicro)
                    .padding(.top, .space12)
            }

            Section {
                Header(title: "Compare days") {
                    SkeletonBar(width: 88, height: 8, delay: 0.1)
                }
            } content: {
                SkeletonBar(width: 76, height: 8, delay: 0.1)
                    .matchingLineHeight(.sansMicro)

                ForEach(["Sessions", "Users", "Sessions / user"], id: \.self) { title in
                    VStack(alignment: .leading, spacing: .space6) {
                        Text(verbatim: title).font(.sansCaptionStrong)

                        SkeletonBar(width: 172, height: 8, delay: 0.15)
                        SkeletonBar(width: 150, height: 8, delay: 0.2)
                    }
                    .frame(height: 54)
                    .padding(.top, .space10)
                }
            }

            Separator()
                .padding(.horizontal, .spaceGutter)

            SkeletonBar(width: 128, height: 8, delay: 0.2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: .rowSubtitle)
                .padding(.horizontal, .spaceGutter)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Loading sessions"))
    }
}
