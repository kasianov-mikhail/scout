//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

extension View {
    func fadingLine(width: CGFloat = 28) -> some View {
        ViewThatFits(in: .horizontal) {
            fixedSize()

            fixedSize()
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                .fadingEdge(width: width)
        }
        .lineLimit(1)
    }

    func fadingEdge(width: CGFloat) -> some View {
        mask(alignment: .trailing) {
            HStack(spacing: 0) {
                Rectangle()
                    .fill(.black)
                LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: width)
            }
        }
    }
}

#Preview {
    VStack(alignment: .leading) {
        Text(verbatim: "Fits without fading")
            .fadingLine()

        Text(verbatim: "A long line that runs out of room and fades")
            .fadingLine()
    }
    .frame(width: 180, alignment: .leading)
}
