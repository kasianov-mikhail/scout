//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import SwiftUI

struct SettingsReadoutRow: View {
    var value: String? = nil
    var caption: String? = nil
    var captionSkeletonWidth: CGFloat? = nil
    var skeletonWidth: CGFloat = 74
    var horizontalPadding: CGFloat = .space8

    var body: some View {
        HStack(alignment: value == nil ? .center : .firstTextBaseline, spacing: .space4) {
            if let value {
                Text(verbatim: value)
                    .font(.roundedNumberS)
                    .lineLimit(1)
            } else {
                SkeletonBar(width: skeletonWidth, height: 16, delay: 0)
            }

            if let caption {
                Text(verbatim: caption)
                    .font(.sansCaption)
                    .foregroundStyle(Color.textMuted)
                    .lineLimit(1)
            } else if let captionSkeletonWidth {
                SkeletonBar(width: captionSkeletonWidth, height: 9, delay: 0)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, horizontalPadding)
        .frame(height: .rowRegular)
    }
}
