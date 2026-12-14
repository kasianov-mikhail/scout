//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import SwiftUI

extension NetworkHourView {
    struct Placeholder: View {
        let date: Date

        var body: some View {
            LazyVStack(alignment: .leading, spacing: 0) {
                ListTitle(title: DateFormatter.networkHourLabel.string(from: date))
                    .padding(.horizontal, .gutter)

                NetworkEndpointHeader.Placeholder()
                    .padding(.horizontal, .gutter)

                Section(rowEdges: .bottom) {
                    Header(title: "Status")
                    Separator()
                } content: {
                    SkeletonBar(height: 10, delay: 0.16, cornerRadius: .radiusBadge)
                        .padding(.bottom, .space6)

                    ForEach([0, 2, 3], id: \.self) { index in
                        NetworkStatusRowPlaceholder(label: StatusBuckets.classes[index], showsDivider: index != 3)
                    }
                }

                Section {
                    Header(title: "Latency")
                    Separator()
                } content: {
                    NetworkLatencyChart(histogram: LatencyHistogram(), isLoading: true)

                    NetworkPercentileRow(percentiles: nil, isLoading: true)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "Loading"))
        }
    }
}

private struct NetworkStatusRowPlaceholder: View {
    let label: String
    let showsDivider: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: .space8) {
                SkeletonBar(width: 8, height: 8, delay: 0.24, cornerRadius: .radiusBar)
                    .frame(width: 14, alignment: .leading)

                Text(verbatim: label)
                    .font(.weighted(size: 13, weight: .regular, design: .monospaced))
                    .frame(width: 44, alignment: .leading)
                SkeletonBar(width: 28, height: 9, delay: 0.24)
                    .frame(maxWidth: .infinity, alignment: .leading)
                SkeletonBar(width: 28, height: 9, delay: 0.24)
                    .frame(width: 56, alignment: .trailing)
            }
            .frame(height: .rowCompact)

            if showsDivider {
                Separator.dashed
            }
        }
    }
}
