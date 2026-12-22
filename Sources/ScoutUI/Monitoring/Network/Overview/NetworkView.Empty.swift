//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

extension NetworkView {
    struct Empty: View {
        var body: some View {
            VStack(spacing: 0) {
                Text(verbatim: "0")
                    .font(.sansRow)
                    .padding(.top, .space4)
                    .padding(.bottom, .space12)
                    .hidden()

                SectionGap()

                previewRows
                    .padding(.horizontal, .spaceGutter)

                message
                    .padding(.top, .space24)
                    .padding(.horizontal, .spaceGutter)
            }
        }

        private var previewRows: some View {
            VStack(spacing: 0) {
                NetworkLedgerHeader(sort: .constant(.init(column: .requests)), isLoading: true)
                    .hidden()
                Separator()

                VStack(spacing: 0) {
                    EmptyEndpoint(pathWidth: nil, requestsWidth: 82)
                    EmptyEndpoint(pathWidth: 197, requestsWidth: 132)
                    EmptyEndpoint(pathWidth: 164, requestsWidth: 99)
                }
                .mask {
                    LinearGradient(
                        stops: [.init(color: .black, location: 0.25), .init(color: .clear, location: 1)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
            }
            .accessibilityHidden(true)
        }

        private var message: some View {
            VStack(spacing: 0) {
                FeedbackMessage(
                    systemImage: "globe",
                    title: "No requests",
                    description: "No network requests have been recorded in this period."
                )
            }
            .frame(maxWidth: .infinity)
        }
    }

    private struct EmptyEndpoint: View {
        let pathWidth: CGFloat?
        let requestsWidth: CGFloat

        var body: some View {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: .space12) {
                    EmptyBar(width: pathWidth, height: 10)
                        .opacity(pathWidth == nil ? 0 : 1)

                    HStack(spacing: .space8) {
                        EmptyBar(width: requestsWidth, height: 8)
                            .padding(.leading, .space4)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        EmptyBar(width: 28, height: 8)
                            .frame(width: 56, alignment: .trailing)
                        EmptyBar(width: 28, height: 8)
                            .frame(width: 64, alignment: .trailing)
                    }
                }
                .frame(height: .rowChart)

                Separator.dashed
            }
        }
    }
}
