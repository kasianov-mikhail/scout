//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import SwiftUI

struct FeedbackMessage: View {
    let systemImage: String
    let title: String
    let description: String
    var descriptionWidth: CGFloat? = nil
    var titleIsHeader = false

    var body: some View {
        VStack(spacing: 0) {
            Image(systemName: systemImage)
                .font(.book(size: 24))
                .foregroundStyle(Color.textMuted)
                .frame(width: 64, height: 64)
                .background(Color.surfaceGrey, in: Circle())
                .accessibilityHidden(true)

            Text(verbatim: title)
                .font(.scoutTitle)
                .padding(.top, .space12)
                .accessibilityAddTraits(titleIsHeader ? .isHeader : [])

            Text(verbatim: description)
                .font(.scoutRow)
                .foregroundStyle(Color.textMuted)
                .multilineTextAlignment(.center)
                .frame(maxWidth: descriptionWidth)
                .padding(.top, .space4)
        }
    }
}
