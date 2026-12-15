//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct OutlineChip: View {
    let text: String
    var monospaced = false

    var body: some View {
        Text(verbatim: text)
            .font(.sansCaption)
            .monospaced(monospaced)
            .lineLimit(1)
            .padding(.horizontal, .space8)
            .frame(height: .heightOutlineChip)
            .overlay {
                Capsule().stroke(Color.lineSubtle, lineWidth: .strokeHairline)
            }
    }
}

#Preview {
    HStack(spacing: .space6) {
        OutlineChip(text: "iPhone 15 Pro")
        OutlineChip(text: "2.4.1 (214)", monospaced: true)
    }
}
