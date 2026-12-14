//
// Copyright 2024 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct ParamList: View {
    let items: [ParamProvider.Item]

    @StateObject private var model: ParamListModel

    init(items: [ParamProvider.Item]) {
        self.items = items
        self._model = StateObject(wrappedValue: ParamListModel(items: items))
    }

    private var text: String {
        items.map(\.description).joined(separator: "\n")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if !items.isEmpty {
                    Section(rowEdges: .vertical) {
                        rows
                    }
                }

                ParamRawView(raw: model.raw)
            }
        }
        .scrollIndicators(.hidden)
        .navigationTitle(en: "Params")
        .largeNavigationTitle()
        .exportToolbar(text: text)
        .resetsTint()
    }

    private var rows: some View {
        LazyVStack(spacing: 0) {
            ForEach(items) { item in
                ParamRow(item: item)
                    .frame(height: .rowRegular)

                if item.id != items.last?.id {
                    Separator()
                }
            }
        }
    }
}

struct ParamRow: View {
    let item: ParamProvider.Item

    var body: some View {
        let value = ParamValue(parsing: item.value)

        ParamValueRow(
            value: value,
            label: item.key,
            labelStyle: .secondary,
            summaryStyle: value.isContainer ? .secondary : .primary
        )
        .lineLimit(1)
    }
}

#Preview {
    NavigationStack {
        ParamList(items: ParamProvider.Item.sampleMetrics)
    }
    .environmentObject(Tint())
}
