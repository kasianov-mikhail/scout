//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import Scout
import SwiftUI

struct ActiveUserMetricView: View {
    let metric: ActiveUsersMetric
    let isActive: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: .space2) {
            Text(verbatim: metric.kind.title.uppercased())
                .font(.sansCaptionStrong)
                .foregroundStyle(isActive ? Color.textPrimary : Color.textMuted)

            Text(verbatim: metric.valueLabel)
                .font(.roundedNumberL)
                .foregroundStyle(isActive ? Color.textPrimary : Color.textSecondary)
                .frame(height: 34, alignment: .leading)

            Text(verbatim: metric.deltaLabel)
                .font(.sansCaption)
                .foregroundStyle(metric.delta >= 0 ? Color.textSuccess : Color.fillDanger)
        }
        .padding(.bottom, .space10)
    }
}
