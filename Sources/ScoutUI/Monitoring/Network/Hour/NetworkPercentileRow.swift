//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct NetworkPercentileRow: View {
    let percentiles: Percentiles?
    var isLoading = false

    var body: some View {
        HStack(spacing: .space16) {
            item(label: "p50", value: percentiles?.p50.duration ?? "—", color: .primary, font: .monoValue)
            item(label: "p90", value: percentiles?.p90.duration ?? "—", color: .primary, font: .monoValue)
            item(
                label: "p99",
                value: percentiles.map(\.p99.duration) ?? "—",
                color: percentiles.map(\.p99.networkP99Color) ?? Color.textMuted,
                font: percentiles?.p99.networkP99Font ?? .monoValue
            )
        }
        .font(.monoCaption)
        .padding(.top, .space10)
    }

    private func item(label: String, value: String, color: Color, font: Font) -> some View {
        HStack(spacing: .space6) {
            Text(verbatim: label)
                .foregroundStyle(Color.textMuted)
            if isLoading {
                SkeletonBar(width: 34, height: 9, delay: 0.8)
                    .matchingLineHeight(font)
            } else {
                Text(verbatim: value)
                    .font(font)
                    .foregroundStyle(color)
            }
        }
    }
}
