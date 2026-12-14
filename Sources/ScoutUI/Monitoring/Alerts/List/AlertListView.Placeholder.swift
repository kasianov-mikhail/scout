//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

extension AlertListView {
    struct Placeholder: View {
        var showsNotificationsBanner = false

        var body: some View {
            LazyVStack(alignment: .leading, spacing: 0) {
                if showsNotificationsBanner {
                    banner
                        .padding(.horizontal, .gutter)
                }

                Section {
                    AlertListLegend()
                }

                Section(rowEdges: .vertical) {
                    Header(title: "Firing") {
                        SkeletonBar(width: 28, height: 10, delay: 0)
                    }

                    Separator()
                } content: {
                    row(titleWidth: 95, delay: 0, isLast: true)
                }

                Section(rowEdges: .vertical) {
                    Header(title: "Armed") {
                        SkeletonBar(width: 28, height: 10, delay: 0.08)
                    }

                    Separator()
                } content: {
                    row(titleWidth: 69, delay: 0.08, isLast: false)
                    row(titleWidth: 120, delay: 0.16, isLast: false)
                    row(titleWidth: 52, delay: 0.24, isLast: false)
                    row(titleWidth: 95, delay: 0.32, isLast: true)
                }

                Section(rowEdges: .vertical) {
                    Header(title: "Muted") {
                        SkeletonBar(width: 28, height: 10, delay: 0.40)
                    }

                    Separator()
                } content: {
                    row(titleWidth: 69, delay: 0.40, isLast: true)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "Loading"))
        }

        private var banner: some View {
            VStack(spacing: 0) {
                HStack(spacing: .space12) {
                    SkeletonBar(width: 20, height: 20, delay: 0, cornerRadius: .radiusBadge)

                    VStack(alignment: .leading, spacing: .space2) {
                        SkeletonBar(width: 120, height: 11, delay: 0)
                        SkeletonBar(width: 74, height: 9, delay: 0)
                    }

                    Spacer(minLength: 0)

                    SkeletonBar(width: 46, height: 11, delay: 0)
                }
                .frame(height: 60)

                Separator()
            }
        }

        private func row(titleWidth: CGFloat, delay: Double, isLast: Bool) -> some View {
            VStack(alignment: .leading, spacing: .space6) {
                SkeletonBar(width: titleWidth, height: 11, delay: delay)
                    .frame(height: 19)

                HStack {
                    SkeletonBar(width: 120, height: 9, delay: delay)

                    Spacer()

                    SkeletonBar(width: 28, height: 10, delay: delay)
                }
                .frame(height: 16)

                AlertHealthStrip.Placeholder(delay: delay)
                    .padding(.top, .space4)
            }
            .padding(.top, .space12)
            .bottomSpacing(.space12, separator: !isLast ? Separator() : nil)
        }
    }
}

#Preview("Alerts loading") {
    NavigationStack {
        ScrollView {
            AlertListView.Placeholder()
        }
        .scrollIndicators(.hidden)
        .navigationTitle(en: "Alerts")
        .inlineNavigationTitle(divider: nil)
    }
}
