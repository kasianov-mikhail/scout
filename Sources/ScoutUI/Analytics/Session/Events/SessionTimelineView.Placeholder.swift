//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

extension SessionTimelineView {
    struct Placeholder: View {
        private let rows = SessionSkeletonRow.samples

        var body: some View {
            ScrollView {
                LazyVStack(spacing: 0) {
                    Section {
                        summary
                    }

                    Separator()
                        .padding(.horizontal, .spaceGutter)

                    Section {
                        chips
                    }

                    Section(rowEdges: .vertical) {
                        Header(title: "Events", note: "from session start")
                        Separator()
                    } content: {
                        ForEach(rows.indices, id: \.self) { index in
                            SessionSkeletonRowView(row: rows[index], delay: Double(index) * 0.08 + 0.24)
                                .padding(.horizontal, -.spaceGutter)
                        }
                    }
                }
            }
            .scrollIndicators(.hidden)
            .scrollDisabled(true)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "Loading"))
        }

        private var summary: some View {
            HStack(spacing: .space4) {
                SkeletonBar(width: 74, height: 9, delay: 0.08)
                    .matchingLineHeight(.sansRow)
                SkeletonBar(width: 120, height: 9, delay: 0.08)
                    .matchingLineHeight(.sansRow)
                Spacer()
            }
        }

        private var chips: some View {
            FlowLayout(spacing: .space6) {
                ForEach(SessionSkeletonChip.samples) { chip in
                    SkeletonBar(width: chip.width, height: 9, delay: 0.16)
                        .padding(.horizontal, .space8)
                        .frame(height: .heightOutlineChip)
                        .overlay {
                            Capsule().stroke(Color.lineSubtle, lineWidth: .strokeHairline)
                        }
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        SessionTimelineView.Placeholder()
            .navigationTitle(en: "Session")
            .inlineNavigationTitle()
    }
}
