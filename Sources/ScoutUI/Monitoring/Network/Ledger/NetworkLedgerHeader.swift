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

struct NetworkColumnSort {
    enum Column {
        case date, requests, successRate, p99
    }

    private(set) var column: Column
    private(set) var isDescending = true

    init(column: Column) {
        self.column = column
    }

    mutating func select(_ column: Column) {
        isDescending = self.column != column || !isDescending
        self.column = column
    }

    func sorted(_ endpoints: [NetworkEndpoint]) -> [NetworkEndpoint] {
        switch column {
        case .date, .requests:
            return isDescending ? endpoints : sorted(endpoints) { $0.requests }
        case .successRate:
            return sorted(endpoints) { $0.successRate?.value }
        case .p99:
            return sorted(endpoints) { $0.p99 }
        }
    }

    func sorted(_ rows: [NetworkLedgerRow]) -> [NetworkLedgerRow] {
        switch column {
        case .date:
            return isDescending ? rows : sorted(rows) { $0.date }
        case .requests:
            return sorted(rows) { $0.requests }
        case .successRate:
            return sorted(rows) { $0.successRate?.value }
        case .p99:
            return sorted(rows) { $0.p99 }
        }
    }

    private func sorted<Row, Value: Comparable>(_ rows: [Row], by value: (Row) -> Value?) -> [Row] {
        rows.sorted { lhs, rhs in
            guard let first = value(lhs) else {
                return false
            }
            guard let second = value(rhs) else {
                return true
            }

            return isDescending ? first > second : first < second
        }
    }
}
