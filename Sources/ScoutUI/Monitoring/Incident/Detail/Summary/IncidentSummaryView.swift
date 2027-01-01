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

    var body: some View {
        let available = summary.affected.filter { !$0.segments.isEmpty }

        LazyVStack(alignment: .leading, spacing: 0) {
            Section {
                message
            }

            Separator()
                .padding(.horizontal, .spaceGutter)

            Section {
                cards
            }

            if !available.isEmpty {
                Section(rowEdges: .vertical) {
                    Header(title: "Affected")
                    Separator()
                } content: {
                    ForEach(Array(available.enumerated()), id: \.element.id) { index, affected in
                        NavigationLink {
                            IncidentAffectedDetailView(
                                title: summary.title,
                                kind: summary.kind,
                                categories: summary.affected,
                                initialCategory: affected.id
                            )
                        } label: {
                            IncidentAffectedRow(affected: affected)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.solid)

                        if index < available.count - 1 {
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
                Header(title: "Occurrences")

                if !records.isEmpty {
                    Separator()
                }
            } content: {
                ForEach(Array(records.prefix(4).enumerated()), id: \.element.id) { index, record in
                    row(record)
                        .frame(height: .rowRegular)

                    if index < min(records.count, 4) - 1 {
                        Separator()
                    }
                }
            }
        }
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
    let comparison = IncidentComparison(records: [Crash].samples, previous: [], range: .week, now: Date())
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
                        comparison.occurrences(value: "12"),
                        comparison.devices(value: "8"),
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
