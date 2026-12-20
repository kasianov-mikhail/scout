//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct RetentionHero: View {
    let value: String?
    let subtitle: String
    let placeholderWidth: CGFloat
    let showsSeparator: Bool

    init(value: String, subtitle: String, showsSeparator: Bool = true) {
        self.value = value
        self.subtitle = subtitle
        self.placeholderWidth = 0
        self.showsSeparator = showsSeparator
    }

    init(subtitle: String, placeholderWidth: CGFloat, showsSeparator: Bool = true) {
        self.value = nil
        self.subtitle = subtitle
        self.placeholderWidth = placeholderWidth
        self.showsSeparator = showsSeparator
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: .space8) {
            if let value {
                Text(verbatim: value)
                    .font(.roundedNumberXL)
                    .monospacedDigit()
                    .frame(height: 40, alignment: .leading)
            } else {
                SkeletonBar(width: placeholderWidth, height: 24, delay: 0.08)
                    .frame(height: 40, alignment: .leading)
                    .alignmentGuide(.firstTextBaseline) { _ in 32 }
            }

            Text(verbatim: subtitle)
                .font(.sansBody)
                .foregroundStyle(Color.textMuted)
        }
        .padding(.top, .space12)
        .bottomSpacing(.space12, separator: showsSeparator ? Separator() : nil)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview {
    VStack {
        RetentionHero(value: "1,168", subtitle: "people kept")
        RetentionHero(subtitle: "people kept", placeholderWidth: 120)
    }
}
