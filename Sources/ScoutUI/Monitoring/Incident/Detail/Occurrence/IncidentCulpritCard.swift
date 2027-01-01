//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct IncidentCulpritCard<Element: Incident & IncidentDetailInfo>: View {
    let element: Element
    let culprit: IncidentStackRow
    let caller: IncidentStackRow?

    var body: some View {
        VStack(alignment: .leading, spacing: .space2) {
            Text(verbatim: element.detailCulprit)
                .font(.sansMicro)
                .foregroundStyle(Color.textSecondary)

            if let symbol = culprit.symbol {
                Text(verbatim: symbol)
                    .font(.monoNavEvent)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let location = culprit.location {
                Text(verbatim: location.text)
                    .font(.monoValue)
                    .foregroundStyle(Element.kind.textColor)
            }

            if let caller, let callerSymbol = caller.bareSymbol, let callerLocation = caller.location {
                let label = Text(verbatim: "called from")
                let method = Text(verbatim: callerSymbol).font(.monoValue).foregroundColor(Color.textPrimary)
                let line = Text(verbatim: "· line \(callerLocation.line)")

                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: .space6) {
                        label
                        method
                        line
                    }

                    label + Text(verbatim: " ") + method + Text(verbatim: " ") + line
                }
                .font(.sansMicro)
                .foregroundStyle(Color.textSecondary)
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, .space12)
        .padding(.vertical, .space12)
        .background {
            RoundedRectangle(cornerRadius: .radiusBlock)
                .fill(Color.surfaceGrey)
        }
    }
}
