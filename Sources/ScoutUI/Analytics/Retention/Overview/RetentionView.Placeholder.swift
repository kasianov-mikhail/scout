//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

extension RetentionView {
    struct Placeholder: View {
        @Binding var day: RetentionDay

        var body: some View {
            LazyVStack(alignment: .leading, spacing: 0) {
                RetentionHero(subtitle: "people kept", placeholderWidth: 99)
                    .padding(.horizontal, .spaceGutter)
                    .accessibilityHidden(true)

                RetentionDayTabs(overview: nil, day: $day)
                    .padding(.horizontal, .spaceGutter)
                    .zIndex(1)

                Section(rowEdges: .vertical) {
                    Header(title: "Kept per install week", note: "day \(day.rawValue)")
                    Separator()
                } content: {
                    ForEach(0..<8, id: \.self) { index in
                        retentionLoadingRow(index: index)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: "Loading"))
            }
        }
    }
}

@MainActor
private func retentionLoadingRow(index: Int) -> some View {
    let delay = 0.24 + Double(index) * 0.08

    return VStack(spacing: 0) {
        HStack(spacing: .space8) {
            SkeletonBar(width: 46, height: 9, delay: delay)
                .frame(width: 52, alignment: .leading)

            SkeletonBar(height: 18, delay: delay, fill: .surfaceGrey)

            SkeletonBar(width: 74, height: 9, delay: delay)
                .frame(width: 76, alignment: .trailing)
        }
        .frame(height: .rowRegular)

        if index < 7 {
            Separator.dashed
        }
    }
}

#Preview("Retention loading") {
    NavigationStack {
        ScrollView {
            RetentionView.Placeholder(day: .constant(.day7))
        }
        .scrollIndicators(.hidden)
        .navigationTitle(en: "Retention")
        .inlineNavigationTitle(divider: nil)
    }
}
