//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct RetentionValueLabel: View {
    let kept: String?
    let rate: String?
    let pending: String?

    var body: some View {
        if let kept, let rate {
            HStack(spacing: 0) {
                Text(verbatim: kept)
                    .font(.monoValueStrong)
                    .foregroundStyle(Color.textSuccess)

                Text(verbatim: " · \(rate)")
                    .foregroundStyle(Color.textMuted)
            }
            .font(.monoValue)
        } else {
            Text(verbatim: pending ?? "—")
                .font(.monoValue)
                .foregroundStyle(Color.textSecondary)
        }
    }
}

#Preview {
    VStack(alignment: .trailing) {
        RetentionValueLabel(kept: "192", rate: "20%", pending: nil)
        RetentionValueLabel(kept: nil, rate: nil, pending: "in 2 d")
    }
}
