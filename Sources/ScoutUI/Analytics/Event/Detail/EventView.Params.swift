//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

extension EventView {
    struct ParamSection: View {
        private static let previewLimit = 3
        private static let transitionID = "params"

        let count: Int

        @Environment(\.database) private var database
        @ObservedObject var param: ParamProvider
        @State private var isParamPresented = false
        @Namespace private var zoom

        var body: some View {
            Section(rowEdges: .vertical) {
                Header(title: "Params") {
                    if case .success = param.result, count > Self.previewLimit {
                        Button {
                            isParamPresented = true
                        } label: {
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(.scoutRowStrong)
                                .foregroundStyle(Color.textLink)
                                .frame(width: 44, height: 44)
                                .contentShape(.rect)
                        }
                        .buttonStyle(.solid)
                        .padding(.trailing, -12)
                        .accessibilityLabel(Text(verbatim: "Show all"))
                    }
                }

                Separator()
            } content: {
                switch param.result {
                case .success(let items):
                    let preview = Array(items.prefix(Self.previewLimit))

                    ForEach(preview, id: \.id) { item in
                        ParamPreviewRow(item: item)
                    }
                case .failure(let error):
                    ErrorRow(description: error.localizedDescription) {
                        await param.fetchAgain(in: database)
                    }
                case nil:
                    let previewCount = min(Self.previewLimit, count)

                    ForEach(0..<previewCount, id: \.self) { index in
                        ParamPreviewPlaceholder(index: index)
                    }
                }
            }
            .zoomSource(Self.transitionID, in: zoom)
            .contentShape(Rectangle())
            .onTapGesture { isParamPresented = true }
            .navigationDestination(isPresented: $isParamPresented) {
                Group {
                    switch param.result {
                    case .success(let items):
                        ParamList(items: items)
                    case .failure(let error):
                        ErrorView(description: error.localizedDescription) {
                            await param.fetchAgain(in: database)
                        }
                    case nil:
                        RingIndicator().frame(maxHeight: .infinity)
                    }
                }
                .zoomTransition(Self.transitionID, in: zoom)
            }
        }
    }

    struct ParamPreviewRow: View {
        let item: ParamProvider.Item

        var body: some View {
            let value = ParamValue(parsing: item.value)

            VStack(spacing: 0) {
                HStack(spacing: .space12) {
                    ParamIcon(value: value)

                    Text(verbatim: item.key)
                        .font(.scoutBody)
                        .foregroundStyle(Color.textSecondary)
                        .lineLimit(1)
                        .fixedSize()
                        .layoutPriority(1)

                    Spacer(minLength: 0)

                    FadingText(text: value.summary)
                        .foregroundStyle(value.isContainer ? .secondary : .primary)
                }
                .lineLimit(1)
                .frame(height: .rowRegular)

                Separator()
            }
        }
    }

    struct ParamPreviewPlaceholder: View {
        let index: Int

        var body: some View {
            let delay = 0.48 + Double(index) * 0.08

            VStack(spacing: 0) {
                HStack(spacing: .space12) {
                    SkeletonBar(width: 20, height: 20, delay: delay, cornerRadius: .radiusBadge)
                        .frame(width: 24, alignment: .leading)

                    SkeletonBar(width: [72, 52, 91][index % 3], height: 11, delay: delay)

                    Spacer(minLength: 0)

                    SkeletonBar(width: 74, height: 11, delay: delay)
                }
                .frame(height: .rowRegular)

                Separator()
            }
        }
    }

    struct FadingText: View {
        let text: String

        var body: some View {
            ViewThatFits(in: .horizontal) {
                label

                label
                    .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                    .fadingEdge(width: 48)
            }
        }

        private var label: some View {
            Text(verbatim: text)
                .font(.scoutEventName)
                .lineLimit(1)
                .fixedSize()
        }
    }
}
