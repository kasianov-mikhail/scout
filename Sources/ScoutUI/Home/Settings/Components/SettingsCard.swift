//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import SwiftUI

struct SettingsCard<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            content()
        }
        .padding(.vertical, .strokeHairline)
        .settingsCardStyle()
    }
}

extension View {
    func settingsCardStyle() -> some View {
        clipShape(RoundedRectangle(cornerRadius: .radiusBlock, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: .radiusBlock, style: .continuous)
                    .stroke(Color.lineSeparator, lineWidth: 0.5)
            }
    }
}

struct SettingsCardAction: View {
    let title: String
    var color = Color.textLink
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 0) {
                Separator(axis: .vertical)

                Text(verbatim: title)
                    .font(.sansRowStrong)
                    .foregroundStyle(color)
                    .padding(.horizontal, .spaceGutter)
                    .frame(maxHeight: .infinity)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.solid)
    }
}
