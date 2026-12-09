//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

extension IncidentGroupPlaceholder {
    var cardTitles: [String] {
        switch kind {
        case .crash:
            [kind.occurrencesTitle, "DEVICES"]
        case .hang:
            [kind.occurrencesTitle, "LONGEST"]
        case .resource:
            [kind.occurrencesTitle, resourceKind?.peakTitle ?? "PEAK"]
        }
    }

    var frames: some View {
        let symbolWidths: [CGFloat] = [158, 115, 196, 86, 158, 115]

        return VStack(alignment: .leading, spacing: 0) {
            ForEach(symbolWidths.indices, id: \.self) { index in
                let delay = 0.40 + Double(index) * 0.08

                IncidentStackSkeletonRow(symbolWidth: symbolWidths[index], delay: delay)
            }
        }
        .padding(.vertical, .space16)
    }
}
