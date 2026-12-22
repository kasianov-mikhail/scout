//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct NetworkLedgerPlaceholder: View {
    let title: String
    let primary: String
    let sort: NetworkColumnSort

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            ListTitle(title: title)

            NetworkEndpointHeader.Placeholder()

            SectionGap()
                .padding(.horizontal, -.spaceGutter)

            NetworkLedgerHeader(primary: primary, sort: .constant(sort), isLoading: true)

            ForEach(0..<14, id: \.self) { index in
                NetworkLedgerRowView.Placeholder(index: index, showsDivider: index < 13)
            }
        }
        .padding(.horizontal, .spaceGutter)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Loading"))
    }
}
