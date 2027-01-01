//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct SessionsPlaceholder: View {
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: .space16) {
                ForEach(0..<7, id: \.self) { index in
                    SkeletonBar(height: 28, delay: Double(index) * 0.02)
                }
            }
            .padding(.horizontal, .space20)
            .frame(height: 142)

            Section {
                Header(title: "Sessions by hour")
                Separator()
            } content: {
                SkeletonBar(width: 88, height: 28, delay: 0.1)
                    .frame(height: 43.5)
                HStack(spacing: .space8) {
                    ForEach(0..<24, id: \.self) { index in
                        SkeletonBar(height: 74.5, delay: 0.1 + Double(index) * 0.01)
                    }
                }
                .frame(height: 106, alignment: .bottom)
                Separator()
                SkeletonBar(width: 34, height: 8, delay: 0.2)
                    .frame(height: 21, alignment: .bottom)
            }

            SectionGap()
            Section(rowEdges: .vertical) {
                ForEach(["METRIC", "Sessions", "Users", "Sessions / user"], id: \.self) { title in
                    HStack {
                        Text(verbatim: title).font(title == "METRIC" ? .sansLabelCaps : .sansRow)
                        Spacer()
                        SkeletonBar(width: 160, height: 8, delay: 0.2)
                    }
                    .frame(height: 40)
                    if title == "Sessions" || title == "Users" {
                        Separator.dashed
                    }
                }

                Separator()
                SkeletonBar(width: 128, height: 8, delay: 0.2)
                    .frame(height: .rowSubtitle)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Loading sessions"))
    }
}
