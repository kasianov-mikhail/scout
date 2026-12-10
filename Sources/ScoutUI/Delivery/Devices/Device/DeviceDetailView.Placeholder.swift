//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

extension DeviceDetailView {
    struct Placeholder: View {
        @Binding var range: IncidentRange

        var body: some View {
            LazyVStack(alignment: .leading, spacing: 0) {
                RangeStrip(selection: $range, ranges: IncidentRange.allCases, title: \.title)

                SkeletonBar(width: 194, height: 9, delay: 0)
                    .matchingLineHeight(.scoutRow)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, .space4)
                    .padding(.bottom, .space12)
                    .padding(.horizontal, .gutter)
                    .overlay(alignment: .bottom) {
                        Separator()
                            .padding(.horizontal, .gutter)
                    }

                stats
                    .padding(.horizontal, .gutter)

                SessionsSection.Placeholder()

                Section(title: "History") {
                    ForEach(0..<4, id: \.self) { index in
                        historyRow(index: index, isLast: index == 3)
                    }
                }

                Section(title: "Activity", bottomGap: 0) {
                    SkeletonBar(width: 74, height: 9, delay: 1.2)
                } content: {
                    DeviceActivityChart(
                        points: DeviceActivityPoint.points(sessions: [], range: range, now: .now),
                        showsCounts: range != .month,
                        isLoading: true
                    )
                    .padding(.top, .space12)

                    VStack(alignment: .leading, spacing: .space8) {
                        SkeletonBar(width: 300, height: 9, delay: 1.36)
                        SkeletonBar(width: 120, height: 9, delay: 1.36)
                    }
                    .padding(.top, .space12)
                    .padding(.bottom, .space16)
                }

                Section(title: "When it is used", bottomGap: 0) {
                    UsageGrid(usage: DeviceUsage(sessions: []))
                        .padding(.top, .space12)

                    VStack(alignment: .leading, spacing: .space8) {
                        SkeletonBar(width: 300, height: 9, delay: 1.52)
                        SkeletonBar(width: 120, height: 9, delay: 1.52)
                    }
                    .padding(.top, .space12)
                    .padding(.bottom, .space16)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(verbatim: "Loading"))
        }

        private var stats: some View {
            HStack(spacing: 0) {
                stat(divider: true, leading: 0, trailing: 10)
                stat(divider: true, leading: 10, trailing: 10)
                stat(divider: false, leading: 10, trailing: 0)
            }
            .padding(.bottom, .space6)
        }

        private func stat(divider: Bool, leading: CGFloat, trailing: CGFloat) -> some View {
            VStack(alignment: .leading, spacing: .space2) {
                SkeletonBar(width: 28, height: 18, delay: 0.08)
                    .matchingLineHeight(.scoutNumberL)

                SkeletonBar(width: 40, height: 7, delay: 0.08)
                    .matchingLineHeight(.scoutCaption)
            }
            .padding(.vertical, .space12)
            .padding(.leading, leading)
            .padding(.trailing, trailing)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .trailing) {
                if divider {
                    Separator(axis: .vertical)
                }
            }
        }

        private func historyRow(index: Int, isLast: Bool) -> some View {
            let delay = 0.8 + Double(index) * 0.08
            let widths: [CGFloat] = [88, 64, 112, 48]

            return HStack(spacing: .space12) {
                ZStack {
                    if !isLast {
                        Rectangle()
                            .fill(Color.surfaceBarIdle)
                            .frame(width: 1)
                            .frame(maxHeight: .infinity)
                            .offset(y: 22)
                    }

                    Circle()
                        .fill(Color.surfaceSkeleton)
                        .frame(width: 8, height: 8)
                }
                .frame(width: 8, height: 44)

                SkeletonBar(width: 46, height: 9, delay: delay)
                    .frame(width: 56, alignment: .leading)

                SkeletonBar(width: widths[index], height: 9, delay: delay)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(height: .rowRegular)
        }
    }
}

#Preview("Device loading") {
    NavigationStack {
        ScrollView {
            DeviceDetailView.Placeholder(range: .constant(.week))
        }
        .scrollIndicators(.hidden)
        .navigationTitle(en: "Device")
        .inlineNavigationTitle(divider: nil)
    }
}
