//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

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
