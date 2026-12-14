//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import Scout
import SwiftUI

struct SettingsColumn: View {
    let title: String
    let value: String?
    var skeletonWidth: CGFloat = 46
    var isLast = false

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: .space2) {
                Text(verbatim: title)
                    .font(.scoutMicro)
                    .foregroundStyle(Color.textMuted)
                    .lineLimit(1)

                if let value {
                    Text(verbatim: value)
                        .font(.scoutRowStrong)
                        .lineLimit(1)
                } else {
                    SkeletonBar(width: skeletonWidth, height: 11, delay: 0)
                        .frame(height: 18, alignment: .center)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, .space8)
            .frame(height: .cardColumnHeight)

            if !isLast {
                Separator(axis: .vertical)
            }
        }
    }
}
