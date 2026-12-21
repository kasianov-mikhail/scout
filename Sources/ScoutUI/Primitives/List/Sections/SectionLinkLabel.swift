//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct SectionLinkLabel: View {
    let title: String

    var body: some View {
        Text(verbatim: title)
            .font(.sansRowStrong)
            .foregroundStyle(Color.textLink)
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: .rowSubtitle)
            .contentShape(.rect)
    }
}
