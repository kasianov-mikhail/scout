//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import Scout
import SwiftUI

private let stackSymbolWidths: [CGFloat] = [158, 115, 196, 86, 158, 115, 196, 86, 158, 115, 196, 86, 158]

extension IncidentDetailView {
    struct Placeholder: View {
        let element: Element
        let group: IncidentGroup<Element>?

        var body: some View {
            LazyVStack(alignment: .leading, spacing: 0) {
                Section {
                    summary
                }

                Section(rowEdges: .vertical) {
                    Header(title: "Context")
                    Separator()
                } content: {
                    IncidentContextRows(element: element, group: group, context: nil, isLoading: true, fullyLoading: true)
                }

                Section {
                    Header(title: "Stack Trace") {
                        SkeletonBar(height: 9, delay: 0.72)
                            .frame(maxWidth: stackCaptionWidth)
                    }

                    Separator()
                } content: {
                    stack
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "Loading"))
        }

        private var summary: some View {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(reasonWidths.indices, id: \.self) { index in
                    SkeletonBar(height: 9, delay: 0.08 * Double(index + 1))
                        .frame(maxWidth: reasonWidths[index])
                        .frame(height: 21, alignment: .top)
                }

                SkeletonBar(width: 120, height: 9, delay: 0.32)
                    .frame(height: 24, alignment: .top)
                SkeletonBar(height: 95, delay: 0.36, cornerRadius: .radiusBadge, fill: .surfaceGrey)
                    .padding(.top, .space4)
            }
        }

        private var reasonWidths: [CGFloat] {
            switch Element.kind {
            case .crash:
                [300, 120]
            case .hang:
                [300, 300, 120]
            case .resource:
                [120]
            }
        }

        private var stackCaptionWidth: CGFloat {
            switch Element.kind {
            case .crash:
                188
            case .hang:
                168
            case .resource:
                190
            }
        }

        private var stack: some View {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(stackSymbolWidths.indices, id: \.self) { index in
                    let delay = 0.8 + Double(index) * 0.08
                    IncidentStackSkeletonRow(symbolWidth: stackSymbolWidths[index], delay: delay)
                }
            }
        }
    }
}
