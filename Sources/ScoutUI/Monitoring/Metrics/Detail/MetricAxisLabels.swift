//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import SwiftUI

struct MetricAxisLabels: View {
    let labels: [MetricAxisLabel]
    var topInset: CGFloat = .space4

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width

            ZStack(alignment: .leading) {
                Color.clear
                ForEach(labels.indices, id: \.self) { index in
                    let label = labels[index]
                    let center = width * CGFloat(label.position)

                    Text(verbatim: label.text)
                        .fixedSize()
                        .alignmentGuide(.leading) { dimensions in
                            let left = center - dimensions.width / 2
                            return -max(0, min(left, width - dimensions.width))
                        }
                }
            }
        }
        .frame(height: 14)
        .padding(.top, topInset)
        .font(.monoCaption)
        .foregroundStyle(Color.textMuted)
    }
}
