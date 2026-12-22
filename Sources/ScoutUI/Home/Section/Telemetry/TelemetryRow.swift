//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct TelemetryRow: View {
    enum Side {
        case leading
        case trailing
    }

    let item: TelemetryItem
    let side: Side
    let showsDivider: Bool
    let showsValues: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            TelemetryRowLayout(kind: item.kind, side: side, showsDivider: showsDivider) {
                if showsValues {
                    Text(verbatim: item.caption)
                        .font(.sansCaption)
                        .lineLimit(1)
                        .foregroundStyle(Color.textMuted)
                } else {
                    EmptyBar(width: 62, height: 8)
                }
            } value: {
                if showsValues {
                    Text(verbatim: item.valueLabel)
                        .font(.sansTitle)
                        .monospacedDigit()
                } else {
                    EmptyBar(width: 28, height: 14)
                }
            }
        }
        .buttonStyle(.solid)
    }
}

struct TelemetryRowLayout<Caption: View, Value: View>: View {
    let kind: TelemetryItem.Kind
    let side: TelemetryRow.Side
    let showsDivider: Bool
    var isLoading = false

    @ViewBuilder let caption: () -> Caption
    @ViewBuilder let value: () -> Value

    private let iconWidth: CGFloat = 24
    private var titleInset: CGFloat { iconWidth + .space8 }

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: .space2) {
                    HStack(alignment: .firstTextBaseline, spacing: .space8) {
                        titleWithIcon

                        Spacer(minLength: 0)

                        value()
                    }
                    .frame(height: 20)

                    caption()
                        .frame(height: 16, alignment: .leading)
                        .padding(.leading, titleInset)
                }
                .padding(.leading, side == .trailing ? .space12 : 0)
                .padding(.trailing, side == .leading ? .space12 : 0)
                .frame(height: 66)

                if showsDivider {
                    Separator()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())

            if side == .leading {
                Separator(axis: .vertical)
            }
        }
    }

    private var titleWithIcon: some View {
        Text(verbatim: kind.title)
            .font(.sansRow)
            .lineLimit(1)
            .padding(.leading, titleInset)
            .overlay(alignment: .leading) {
                Image(systemName: kind.systemImage)
                    .font(.book(size: 16))
                    .foregroundStyle(isLoading ? Color.surfaceBarIdle : kind.color)
                    .frame(width: iconWidth)
                    .accessibilityHidden(true)
            }
    }
}

#Preview {
    NavigationStack {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                TelemetryRow(item: TelemetryItem.sample[0], side: .leading, showsDivider: true, showsValues: true) {}
                TelemetryRow(item: TelemetryItem.sample[1], side: .trailing, showsDivider: false, showsValues: true) {}
                TelemetryRow(item: TelemetryItem.sample[2], side: .leading, showsDivider: true, showsValues: false) {}
                TelemetryRow(item: TelemetryItem.sample[3], side: .trailing, showsDivider: false, showsValues: false) {}
            }
            .padding(.horizontal, .spaceGutter)
        }
        .scrollIndicators(.hidden)
    }
}
