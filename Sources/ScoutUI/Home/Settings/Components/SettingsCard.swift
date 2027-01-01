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
