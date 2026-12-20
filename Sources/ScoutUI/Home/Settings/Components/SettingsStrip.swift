//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import SwiftUI

struct SettingsStrip<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        HStack(spacing: 0) {
            content()
        }
        .settingsCardStyle()
    }
}

enum SettingsSegmentState: Equatable {
    case normal
    case error
    case loading
}

struct SettingsSegmentCell: View {
    let title: String
    var detail: String? = nil
    var state = SettingsSegmentState.normal
    let isSelected: Bool
    let showsDivider: Bool

    private var hasDetail: Bool {
        detail != nil || state == .loading
    }

    private func foreground(default color: Color) -> Color {
        if isSelected {
            return .textLink
        }
        if state == .error {
            return .textDanger
        }
        return color
    }

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: .space2) {
                Text(verbatim: title)
                    .font(isSelected ? .sansRowStrong : .sansRow)
                    .foregroundStyle(foreground(default: .textPrimary))
                    .lineLimit(1)

                if hasDetail {
                    if let detail, state != .loading {
                        Text(verbatim: detail)
                            .font(.sansMicro)
                            .foregroundStyle(foreground(default: .textMuted))
                            .lineLimit(1)
                    } else {
                        SkeletonBar(width: 46, height: 7, delay: 0)
                            .frame(height: 13)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: hasDetail ? .rowSubtitle : .rowRegular)
            .padding(.leading, .space12)
            .padding(.trailing, .space8)
            .background(isSelected ? Color.surfaceSelected : Color.clear)

            if showsDivider {
                Separator(axis: .vertical)
            }
        }
        .contentShape(Rectangle())
    }
}
