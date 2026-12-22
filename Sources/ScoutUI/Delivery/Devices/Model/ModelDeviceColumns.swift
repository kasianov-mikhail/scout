//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct ModelDeviceColumns<LastSeen: View, Sessions: View, OS: View, Crashes: View>: View {
    @ViewBuilder let lastSeen: () -> LastSeen
    @ViewBuilder let sessions: () -> Sessions
    @ViewBuilder let os: () -> OS
    @ViewBuilder let crashes: () -> Crashes

    var body: some View {
        HStack(spacing: .space8) {
            lastSeen()
                .frame(width: 84, alignment: .leading)

            sessions()
                .frame(maxWidth: .infinity, alignment: .leading)

            os()
                .frame(width: 44, alignment: .leading)

            crashes()
                .frame(width: 56, alignment: .trailing)
        }
    }
}

struct ModelDeviceHeader: View {
    @Binding var sort: ModelDeviceSort
    var isLoading = false

    var body: some View {
        VStack(spacing: 0) {
            ModelDeviceColumns {
                header(.lastSeen)
            } sessions: {
                header(.sessions)
            } os: {
                header(.os)
            } crashes: {
                header(.crashes, alignment: .trailing)
            }
            .disabled(isLoading)

            Separator()
        }
    }

    private func header(_ column: ModelDeviceSort.Column, alignment: Alignment = .leading) -> some View {
        let isSelected = sort.column == column
        let arrow = sort.isDescending ? " ↓" : " ↑"

        return Button {
            sort.select(column)
        } label: {
            ColumnHeader(title: column.rawValue + (isSelected ? arrow : ""), color: isSelected && !isLoading ? .textLink : .textMuted)
                .fixedSize(horizontal: true, vertical: false)
                .frame(maxWidth: .infinity, alignment: alignment)
                .frame(height: .rowRegular)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: column.rawValue))
        .accessibilityValue(Text(verbatim: isSelected ? (sort.isDescending ? "Descending" : "Ascending") : ""))
    }
}
