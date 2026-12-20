//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct SectionGap: View {
    var body: some View {
        VStack(spacing: 0) {
            Separator(color: .lineGap)
            Color.surfaceGrey
            Separator(color: .lineGap)
        }
        .frame(height: .spaceSection)
        .accessibilityHidden(true)
    }
}

#Preview {
    VStack(alignment: .leading, spacing: 0) {
        Text(verbatim: "Content above")
            .padding(.horizontal, .spaceGutter)
        SectionGap()
        Text(verbatim: "Content below")
            .padding(.horizontal, .spaceGutter)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
}
