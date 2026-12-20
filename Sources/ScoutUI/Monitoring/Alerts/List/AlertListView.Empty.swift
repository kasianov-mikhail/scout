//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

extension AlertListView {
    struct Empty: View {
        let onShowTemplates: () -> Void

        var body: some View {
            ScrollView {
                VStack(spacing: 0) {
                    previewRows
                    message
                        .padding(.top, .space20)
                }
                .padding(.horizontal, .spaceGutter)
            }
            .scrollIndicators(.hidden)
        }

        private var previewRows: some View {
            VStack(spacing: 0) {
                EmptyRule(titleWidth: 200, detailWidth: 133)
                Separator.dashed
                EmptyRule(titleWidth: 229, detailWidth: 163)
                Separator.dashed
                EmptyRule(titleWidth: 170, detailWidth: 104)
            }
            .padding(.top, .space8)
            .mask {
                LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
            }
            .accessibilityHidden(true)
        }

        private var message: some View {
            VStack(spacing: 0) {
                FeedbackMessage(
                    systemImage: "bell",
                    title: "No alert rules",
                    description: "Get notified when crash-free sessions drop or an event spikes."
                )

                Button(action: onShowTemplates) {
                    Text(verbatim: "Start from a template")
                        .font(.sansBody)
                        .foregroundStyle(Color.textLink)
                        .frame(height: .sizeTouchTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private struct EmptyRule: View {
        let titleWidth: CGFloat
        let detailWidth: CGFloat

        var body: some View {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    EmptyBar(width: titleWidth, height: 11)
                    Spacer(minLength: .space8)
                    EmptyBar(width: 28, height: 11)
                }

                EmptyBar(width: detailWidth, height: 9)
                    .padding(.top, .space8)

                HStack(spacing: .space2) {
                    ForEach(0..<20) { _ in
                        EmptyBar(height: 10, cornerRadius: .radiusBar)
                    }
                }
                .padding(.top, .space10)
            }
            .padding(.vertical, .space12)
        }
    }
}
