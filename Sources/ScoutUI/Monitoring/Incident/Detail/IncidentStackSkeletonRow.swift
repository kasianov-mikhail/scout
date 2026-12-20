//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import SwiftUI

struct IncidentStackSkeletonRow: View {
    let symbolWidth: CGFloat
    let delay: Double

    var body: some View {
        HStack(spacing: .space6) {
            SkeletonBar(width: 8, height: 9, delay: delay)
                .frame(width: 18, alignment: .leading)

            SkeletonBar(width: 74, height: 9, delay: delay)
                .frame(width: 128, alignment: .leading)

            SkeletonBar(height: 9, delay: delay)
                .frame(maxWidth: symbolWidth)

            Spacer(minLength: 0)
        }
        .frame(height: .heightCodeLine)
    }
}
