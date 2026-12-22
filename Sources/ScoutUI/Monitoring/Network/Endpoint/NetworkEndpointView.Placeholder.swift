//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

extension NetworkEndpointView {
    struct Placeholder: View {
        @Binding var range: NetworkRange
        let ranges: [NetworkRange]
        let sort: NetworkColumnSort

        var body: some View {
            LazyVStack(alignment: .leading, spacing: 0) {
                RangeStrip(selection: $range, ranges: ranges, title: \.detailTitle)
                    .padding(.horizontal, -.spaceGutter)

                loadingContent
            }
            .padding(.horizontal, .spaceGutter)
        }

        private var loadingContent: some View {
            LazyVStack(alignment: .leading, spacing: 0) {
                NetworkEndpointHeader.Placeholder()

                SectionGap()
                    .padding(.horizontal, -.spaceGutter)

                NetworkLedgerHeader(primary: range.pointComponent.networkTitle, sort: .constant(sort), isLoading: true)

                ForEach(0..<14, id: \.self) { index in
                    NetworkLedgerRowView.Placeholder(index: index, showsDivider: index < 13)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "Loading"))
        }
    }
}
