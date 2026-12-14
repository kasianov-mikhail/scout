//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct IncidentGrid<Cell: View>: View {
    let count: Int
    @ViewBuilder let cell: (Int) -> Cell

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<rows, id: \.self) { row in
                HStack(alignment: .top, spacing: 0) {
                    positioned(row * 2)

                    if row * 2 + 1 < count {
                        Separator(axis: .vertical)
                    }

                    positioned(row * 2 + 1)
                }

                if row < rows - 1 {
                    Separator()
                }
            }
        }
    }

    private var rows: Int {
        (count + 1) / 2
    }

    @ViewBuilder
    private func positioned(_ index: Int) -> some View {
        if index < count {
            cell(index)
                .frame(maxWidth: .infinity, alignment: .topLeading)
        } else {
            Color.clear
                .frame(maxWidth: .infinity)
        }
    }
}
