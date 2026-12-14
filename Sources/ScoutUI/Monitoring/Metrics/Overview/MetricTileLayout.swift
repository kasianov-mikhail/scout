//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct MetricTileLayout<Content: View>: View {
    let isLeading: Bool
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 0) {
                VStack(alignment: .leading, spacing: .space4, content: content)
                    .padding(.top, .space12)
                    .padding(.leading, isLeading ? 0 : .space12)
                    .padding(.trailing, isLeading ? .space24 : .space12)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if isLeading {
                    Separator(axis: .vertical)
                }
            }
            .frame(height: 105, alignment: .top)

            Separator()
        }
    }
}
