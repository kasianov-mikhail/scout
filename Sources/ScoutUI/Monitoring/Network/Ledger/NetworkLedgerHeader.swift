//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct NetworkLedgerHeader: View {
    var primary: String?
    @Binding var sort: NetworkColumnSort
    var isLoading = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: .space8) {
                if let primary {
                    header(primary, column: .date)
                        .frame(width: 58)
                }

                header("REQUESTS", column: .requests)
                header("OK", column: .successRate, alignment: .trailing)
                    .frame(width: 56)
                header("P99", column: .p99, alignment: .trailing)
                    .frame(width: 64)
            }
            .disabled(isLoading)

            Separator()
        }
    }

    private func header(_ title: String, column: NetworkColumnSort.Column, alignment: Alignment = .leading) -> some View {
        let isSelected = sort.column == column
        let arrow = sort.isDescending ? " ↓" : " ↑"

        return Button {
            sort.select(column)
        } label: {
            ColumnHeader(title: title + (isSelected ? arrow : ""), color: isSelected && !isLoading ? .textLink : .textMuted)
                .fixedSize(horizontal: true, vertical: false)
                .frame(maxWidth: .infinity, alignment: alignment)
                .frame(height: .rowRegular)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: title))
        .accessibilityValue(Text(verbatim: isSelected ? (sort.isDescending ? "Descending" : "Ascending") : ""))
    }
}

struct NetworkSortedTable<Row: Identifiable, Content: View>: View {
    var primary: String?
    @Binding var sort: NetworkColumnSort
    let sortedRows: (NetworkColumnSort) -> [Row]
    @ViewBuilder let content: (Row, Bool) -> Content

    var body: some View {
        let rows = sortedRows(sort)

        NetworkLedgerHeader(primary: primary, sort: $sort)

        ForEach(rows) { row in
            content(row, row.id != rows.last?.id)
        }
    }
}
