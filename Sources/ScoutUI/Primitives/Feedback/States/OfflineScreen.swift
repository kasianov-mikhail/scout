//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct OfflineScreen<Action: View>: View {
    @ViewBuilder let action: () -> Action

    var body: some View {
        ErrorScreen {
            VStack(alignment: .leading, spacing: 0) {
                Image(systemName: "wifi")
                    .font(.book(size: 96))
                    .foregroundStyle(Color.surfaceSkeleton)
                    .frame(height: 120)
                    .accessibilityHidden(true)

                Text(verbatim: "You're offline")
                    .font(.scoutHeadline)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, .space8)

                Text(verbatim: "Check your internet connection and try again.")
                    .font(.scoutBody)
                    .foregroundStyle(Color.textMuted)
                    .padding(.top, .space10)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, .space24)
        } actions: {
            action()
        }
    }
}
