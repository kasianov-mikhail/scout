//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct Header<Trailing: View>: View {
    let titles: [String]
    let note: String?
    let trailing: Trailing

    init(title: String, note: String? = nil, @ViewBuilder trailing: () -> Trailing = { EmptyView() }) {
        self.init(titles: [title], note: note, trailing: trailing)
    }

    init(titles: [String], note: String? = nil, @ViewBuilder trailing: () -> Trailing = { EmptyView() }) {
        self.titles = titles
        self.note = note
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(titles.indices, id: \.self) { index in
                Text(verbatim: titles[index].uppercased())
                    .font(.scoutSection)
                    .lineLimit(1)
                    .padding(.leading, index == 0 ? 0 : .space12)
                    .frame(maxWidth: titles.count > 1 ? .infinity : nil, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
            }

            if titles.count == 1 {
                Spacer()
            }

            if let note {
                Text(verbatim: note)
                    .font(.scoutCaption)
                    .foregroundStyle(Color.textMuted)
                    .lineLimit(1)
            }

            trailing
        }
        .frame(height: .sectionHeaderHeight)
    }
}

#Preview {
    ScrollView {
        LazyVStack(alignment: .leading, spacing: 0) {
            SectionGap()
            Header(title: "HISTORY")
            Header(title: "RETENTION", note: "kept on day 7")

            Header(title: "SESSIONS") {
                Text(verbatim: "TIMELINE")
                    .font(.scoutSectionAction)
                    .foregroundStyle(Color.textLink)
            }

            SectionGap()
            Header(titles: ["TELEMETRY", "INCIDENTS"])
            Header(title: "DEVICES")
        }
    }
    .scrollIndicators(.hidden)
}
