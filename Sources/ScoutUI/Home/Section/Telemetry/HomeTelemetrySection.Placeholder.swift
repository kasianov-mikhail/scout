//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

extension HomeTelemetrySection {
    struct Placeholder: View {
        var body: some View {
            Section(bottomGap: .space2) {
                SectionHeader(titles: ["TELEMETRY", "INCIDENTS"])
            } content: {
                LazyVGrid(columns: telemetryColumns, spacing: 0) {
                    ForEach(Array([TelemetryItem.Kind.events, .crashes, .metrics, .hangs, .network, .resources].enumerated()), id: \.element) { index, kind in
                        row(kind: kind, index: index)
                    }
                }
                .overlay {
                    Separator(axis: .vertical)
                }
            }
        }

        private func row(kind: TelemetryItem.Kind, index: Int) -> some View {
            let delay = 0.72 + Double(index / 2) * 0.08

            return TelemetryRowLayout(
                kind: kind,
                side: index.isMultiple(of: 2) ? .leading : .trailing,
                showsDivider: index / 2 < 2,
                isLoading: true
            ) {
                SkeletonBar(width: 74, height: 8, delay: delay)
            } value: {
                SkeletonBar(width: 28, height: 11, delay: delay)
            }
        }
    }
}
