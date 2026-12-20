//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import SwiftUI

struct ParamValueRow: View {
    let value: ParamValue
    let label: String
    let labelStyle: HierarchicalShapeStyle
    let summaryStyle: HierarchicalShapeStyle

    var body: some View {
        HStack(spacing: .space12) {
            ParamIcon(value: value)

            Text(verbatim: label)
                .font(.sansRow)
                .foregroundStyle(labelStyle)
                .fadingLine()

            Text(verbatim: value.summary)
                .font(.monoRow)
                .foregroundStyle(summaryStyle)
                .fadingLine(width: 48)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
}
