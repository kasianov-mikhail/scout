//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import SwiftUI

struct IncidentStackView: View {
    let stack: IncidentStack
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(stack.rows) { row in
                IncidentStackRowView(row: row, isCulprit: stack.culprit?.id == row.id, color: color)
            }
        }
    }
}

private struct IncidentStackRowView: View {
    let row: IncidentStackRow
    let isCulprit: Bool
    let color: Color

    var body: some View {
        HStack(spacing: .space6) {
            Text(verbatim: "\(row.id)")
                .frame(width: 18, alignment: .leading)

            Text(verbatim: row.image)
                .fadingLine()
                .frame(width: 128, alignment: .leading)

            Text(verbatim: row.symbol ?? "")
                .fadingLine()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(isCulprit || row.location != nil ? .monoValueStrong : .monoValue)
        .foregroundStyle(foreground)
        .lineLimit(1)
        .frame(height: .heightCodeLine)
        .accessibilityElement(children: .combine)
    }

    private var foreground: Color {
        if isCulprit {
            return color
        }
        if row.location != nil {
            return .textPrimary
        }
        return Color.textMuted
    }
}
