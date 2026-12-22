//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct ScrollStrip<Content: View>: View {
    var spacing: CGFloat = .space20

    private let content: Content

    init(spacing: CGFloat = .space20, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    var body: some View {
        Group {
            if #available(iOS 17.0, macOS 14.0, *) {
                strip.scrollClipDisabled()
            } else {
                strip
            }
        }
        .padding(.top, .space12)
    }

    private var strip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: spacing) {
                content
            }
            .padding(.horizontal, .spaceGutter)
        }
    }
}

#Preview {
    ScrollStrip {
        ForEach(0..<20, id: \.self) { index in
            Text(verbatim: "Item \(index)")
                .font(.roundedNumberL)
                .foregroundStyle(Color.textPrimary)
        }
    }
    .padding(.vertical)
}
