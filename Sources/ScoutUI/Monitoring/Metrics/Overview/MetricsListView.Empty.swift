//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

extension MetricsListView {
    struct Empty: View {
        private let guide = URL(string: "https://github.com/kasianov-mikhail/scout/blob/main/docs/USAGE.md#recording-metrics")!

        var body: some View {
            VStack(spacing: 0) {
                SectionGap()
                    .padding(.top, .space8)

                previewGrid
                    .padding(.horizontal, .gutter)

                message
                    .padding(.top, .space12)
                    .padding(.horizontal, .gutter)
            }
        }

        private var previewGrid: some View {
            VStack(spacing: 0) {
                ForEach(0..<2, id: \.self) { _ in
                    HStack(spacing: .space24) {
                        tile
                        tile
                    }
                    .overlay(alignment: .bottom) {
                        Separator.dashed
                    }
                }
            }
            .mask {
                LinearGradient(
                    stops: [.init(color: .black, location: 0.13), .init(color: .clear, location: 1)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .accessibilityHidden(true)
        }

        private var tile: some View {
            VStack(alignment: .leading, spacing: 0) {
                EmptyBar(width: 117, height: 9)

                EmptyBar(width: 77, height: 20, cornerRadius: .radiusBadge)
                    .padding(.top, .space12)

                EmptyBar(height: 28)
                    .padding(.top, .space8)
                    .padding(.trailing, .space12)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 14)
        }

        private var example: AttributedString {
            var label = AttributedString("\"api_calls\"")
            label.foregroundColor = .textWarning

            return AttributedString("Counter(label: ") + label + AttributedString(")\n    .increment()")
        }

        private var message: some View {
            VStack(spacing: 0) {
                Image(systemName: "chart.bar")
                    .font(.book(size: 24))
                    .foregroundStyle(Color.textMuted)
                    .frame(width: 64, height: 64)
                    .background(Color.surfaceGrey, in: Circle())
                    .accessibilityHidden(true)

                Text(verbatim: "No metrics yet")
                    .font(.scoutTitle)
                    .padding(.top, .space12)

                Text(verbatim: "Record a counter, timer or gauge from your code.")
                    .font(.scoutRow)
                    .foregroundStyle(Color.textMuted)
                    .multilineTextAlignment(.center)
                    .padding(.top, .space4)

                Text(example)
                    .lineSpacing(.space4)
                    .frame(maxWidth: 314, minHeight: 44, alignment: .leading)
                    .codeChipStyle()
                    .padding(.top, .space12)

                Link(destination: guide) {
                    Text(verbatim: "Read the guide")
                        .font(.scoutBody)
                        .foregroundStyle(Color.textLink)
                        .frame(height: .touchTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity)
        }
    }
}
