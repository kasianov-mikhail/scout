//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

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
