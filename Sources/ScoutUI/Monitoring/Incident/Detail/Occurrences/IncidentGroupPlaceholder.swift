//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct IncidentGroupPlaceholder: View {
    let kind: IncidentKind
    var resourceKind: ResourceKind? = nil

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            Section {
                message
            }

            Separator()
                .padding(.horizontal, .gutter)

            Section {
                cards
            }

            Section {
                Header(title: "Affected")
                Separator()
            } content: {
                ForEach(Array(IncidentAffected.titles.enumerated()), id: \.offset) { item in
                    incidentGroupAffectedRow(title: item.element, delay: 0.16 + Double(item.offset) * 0.08)

                    if item.offset < IncidentAffected.titles.count - 1 {
                        Separator()
                            .frame(height: .affectedRowSpacing)
                    }
                }
            }

            Section {
                Header(title: "Stack Trace", note: kind.stackCaption)
                Separator()
            } content: {
                frames
            }

            Section(rowEdges: .vertical) {
                Header(title: "Occurrences")
                Separator()
            } content: {
                ForEach(0..<4, id: \.self) { index in
                    incidentGroupOccurrenceRow(index: index)
                        .frame(height: .rowRegular)

                    if index < 3 {
                        Separator()
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Loading"))
    }

    private var message: some View {
        VStack(alignment: .leading, spacing: .space6) {
            VStack(alignment: .leading, spacing: 0) {
                SkeletonBar(height: 11, delay: 0)
                    .frame(maxWidth: .infinity)
                    .frame(height: 21)

                SkeletonBar(width: 194, height: 11, delay: 0)
                    .frame(height: 21)
            }

            SkeletonBar(width: 194, height: 9, delay: 0)
                .frame(height: 15)
        }
    }
}

@MainActor
private func incidentGroupAffectedRow(title: String, delay: Double) -> some View {
    VStack(alignment: .leading, spacing: .space8) {
        HStack {
            Text(verbatim: title)
                .font(.scoutRow)

            Spacer()

            SkeletonBar(width: 28, height: 11, delay: delay)
        }

        SkeletonBar(height: 8, delay: delay, cornerRadius: .radiusBadge, fill: .surfaceGrey)

        HStack(spacing: .space12) {
            SkeletonBar(width: 74, height: 9, delay: delay)
                .matchingLineHeight(.scoutFootnote)
            SkeletonBar(width: 46, height: 9, delay: delay)
            SkeletonBar(width: 46, height: 9, delay: delay)
        }
    }
    .frame(height: .rowAffected)
}

@MainActor
private func incidentGroupOccurrenceRow(index: Int) -> some View {
    let delay = 0.88 + Double(index) * 0.08

    let valueWidths: [CGFloat] = [127, 103, 127, 89]

    return HStack {
        SkeletonBar(width: index < 2 ? 85 : 119, height: 11, delay: delay)

        Spacer()

        SkeletonBar(width: valueWidths[index], height: 9, delay: delay)
    }
}

#Preview("Crash group loading") {
    NavigationStack {
        ScrollView {
            IncidentGroupPlaceholder(kind: .crash)
        }
        .scrollIndicators(.hidden)
        .monospacedNavigationTitle(en: "NSRangeException", divider: IncidentKind.crash.border)
        .toolbarBackground(IncidentKind.crash.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }
}

#Preview("Hang group loading") {
    NavigationStack {
        ScrollView {
            IncidentGroupPlaceholder(kind: .hang)
        }
        .scrollIndicators(.hidden)
        .monospacedNavigationTitle(en: "Main Thread Blocked", divider: IncidentKind.hang.border)
        .toolbarBackground(IncidentKind.hang.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }
}

#Preview("Resource group loading") {
    NavigationStack {
        ScrollView {
            IncidentGroupPlaceholder(kind: .resource, resourceKind: .cpu)
        }
        .scrollIndicators(.hidden)
        .monospacedNavigationTitle(en: "CPU Exception", divider: IncidentKind.resource.border)
        .toolbarBackground(IncidentKind.resource.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }
}
