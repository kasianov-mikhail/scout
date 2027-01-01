//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct AxisLabelRow: View {
    let start: String
    let middle: String?
    let end: String
    let topInset: CGFloat
    let design: Font.Design

    var body: some View {
        HStack(spacing: 0) {
            Text(verbatim: start)

            Spacer()

            if let middle {
                Text(verbatim: middle)
                Spacer()
            }

            Text(verbatim: end)
        }
        .font(design == .monospaced ? .monoCaption : .sansMicro)
        .foregroundStyle(Color.textMuted)
        .padding(.top, topInset)
    }
}
