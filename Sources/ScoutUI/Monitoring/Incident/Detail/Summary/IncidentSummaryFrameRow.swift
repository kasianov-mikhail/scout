//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct IncidentSummaryFrameRow: View {
    let frame: IncidentStackFrame

    var body: some View {
        HStack(spacing: .space6) {
            Text(verbatim: frame.index)
                .frame(width: 18, alignment: .leading)

            Text(verbatim: frame.image ?? "")
                .fadingLine()
                .frame(width: 128, alignment: .leading)

            Text(verbatim: frame.symbol)
                .fadingLine()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(frame.isApp ? .monoValueStrong : .monoValue)
        .foregroundStyle(frame.isApp ? Color.textPrimary : Color.textMuted)
        .lineLimit(1)
        .frame(height: .heightCodeLine)
    }
}
