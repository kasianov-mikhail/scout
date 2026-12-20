//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct Section<HeaderContent: View, Content: View>: View {
    let rowEdges: Edge.Set
    let header: HeaderContent?
    let content: Content

    init(rowEdges: Edge.Set = [], @ViewBuilder header: () -> HeaderContent? = { EmptyView?.none }, @ViewBuilder content: () -> Content) {
        self.rowEdges = rowEdges
        self.header = header()
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let header {
                SectionGap()
                header.padding(.horizontal, .spaceGutter)
            }

            VStack(alignment: .leading, spacing: 0) {
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, .spaceGutter)
            .padding(.top, rowEdges.contains(.top) ? 0 : .space12)
            .padding(.bottom, bottomPadding)
        }
    }

    private var bottomPadding: CGFloat {
        if rowEdges.contains(.bottom) {
            .space4
        } else if header != nil {
            .space16
        } else {
            .space12
        }
    }
}

#Preview {
    ScrollView {
        VStack(alignment: .leading, spacing: 0) {
            Section {
                Text(verbatim: "7 days").font(.roundedNumberL)
            }

            Section {
                Header(title: "Releases", note: "last 7 days")
                Separator()
            } content: {
                Text(verbatim: "62% on 3.2.0").font(.roundedNumberM)
            }

            Section(rowEdges: .vertical) {
                Header(title: "Sessions")
                Separator()
            } content: {
                ForEach(0..<3, id: \.self) { index in
                    Text(verbatim: "Session \(index)").frame(height: .rowRegular)
                }
            }
        }
    }
    .dynamicTypeSize(.large)
}
