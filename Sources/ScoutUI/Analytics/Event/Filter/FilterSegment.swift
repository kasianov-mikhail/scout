//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct FilterSegment: View {
    let title: String
    let isSelected: Bool
    let ink: Color
    let fill: Color
    let showsDivider: Bool
    let alignment: Alignment
    var height: CGFloat = 35
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 0) {
                Text(verbatim: title)
                    .font(isSelected ? .scoutRowStrong : .scoutRow)
                    .foregroundStyle(ink)
                    .lineLimit(1)
                    .padding(.horizontal, .space8)
                    .frame(height: height)
                    .frame(maxWidth: .infinity, alignment: alignment)
                    .background(isSelected ? fill : Color.clear)

                if showsDivider {
                    Separator(axis: .vertical)
                }
            }
        }
        .buttonStyle(.solid)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

extension Color {
    static let filterAccent = fillAccent
}
