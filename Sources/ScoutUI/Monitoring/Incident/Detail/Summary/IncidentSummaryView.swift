//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct IncidentSummaryView<Element: Incident, Row: View>: View {
    let summary: IncidentSummary
    let records: [Element]
    @ViewBuilder let row: (Element) -> Row

    @State private var isExpanded = false

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            Section {
                message
            }

            Separator()
                .padding(.horizontal, .spaceGutter)

            Section {
                cards
            }

            if !summary.affected.isEmpty {
                Section(rowEdges: .vertical) {
                    Header(title: "Affected")
                    Separator()
                } content: {
                    ForEach(Array(summary.affected.enumerated()), id: \.element.id) { index, affected in
                        IncidentAffectedRow(affected: affected)

                        if index < summary.affected.count - 1 {
                            Separator()
                        }
                    }
                }
            }

            if !summary.frames.isEmpty {
                Section {
                    Header(title: "Stack Trace", note: summary.stackCaption)
                    Separator()
                } content: {
                    frames
                }
            }

            Section(rowEdges: .vertical) {
                Header(title: "Occurrences") {
                    if records.count > Self.previewLimit {
                        expandButton
                    }
                }

                if !records.isEmpty {
                    Separator()
                }
            } content: {
                let visible = records.prefix(isExpanded ? records.count : Self.previewLimit)

                ForEach(Array(visible.enumerated()), id: \.element.id) { index, record in
                    row(record)
                        .frame(height: .rowRegular)

                    if index < visible.count - 1 {
                        Separator()
                    }
                }
            }
        }
    }

    private static var previewLimit: Int { 4 }

    private var expandButton: some View {
        Button {
            isExpanded.toggle()
        } label: {
            Image(systemName: isExpanded ? "arrow.up.right.and.arrow.down.left" : "arrow.down.left.and.arrow.up.right")
                .font(.sansRowStrong)
                .foregroundStyle(Color.textLink)
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.solid)
        .padding(.trailing, -.space12)
        .accessibilityLabel(Text(verbatim: isExpanded ? "Show fewer occurrences" : "Show all loaded occurrences"))
    }

    private var message: some View {
        VStack(alignment: .leading, spacing: .space6) {
            Text(verbatim: summary.message)
                .font(.monoRow)
                .lineSpacing(3)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(verbatim: summary.meta)
                .font(.sansCaption)
                .foregroundStyle(Color.textMuted)
        }
    }

    private var cards: some View {
        HStack(alignment: .top, spacing: .space24) {
            ForEach(summary.cards) { card in
                IncidentSummaryCardView(card: card, kind: summary.kind)
            }
        }
    }

    private var frames: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(summary.frames) { frame in
                IncidentSummaryFrameRow(frame: frame)
            }
        }
    }
}

#Preview {
    NavigationStack {
        ScrollView {
            IncidentSummaryView(
                summary: IncidentSummary(
                    kind: .crash,
                    label: "Crash",
                    message: Crash.sample.reason,
                    group: IncidentGroup(records: [Crash].samples),
                    breakdown: .sample,
                    cards: [
                        .occurrences(records: [Crash].samples, previous: [], range: .week, value: "12"),
                        .devices(records: [Crash].samples, previous: [], range: .week, value: "8"),
                    ],
                    stack: Crash.sample.stackTrace
                ),
                records: [Crash].samples,
                row: { crash in
                    HStack(spacing: .space8) {
                        Text(verbatim: crash.date?.relativeString ?? "")
                            .font(.sansRow)

                        Spacer()

                        if let label = IncidentBreakdown.sample.occurrenceLabel(record: crash) {
                            Text(verbatim: label)
                                .font(.sansCaption)
                                .foregroundStyle(Color.textMuted)
                                .lineLimit(1)
                        }
                    }
                    .lineLimit(1)
                }
            )
        }
        .scrollIndicators(.hidden)
        .monospacedNavigationTitle(en: "NSRangeException", divider: IncidentKind.crash.border)
        .toolbarBackground(IncidentKind.crash.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }
    .environmentObject(Tint())
}
