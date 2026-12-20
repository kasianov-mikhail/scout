//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct HangGroupDetailView: View {
    @StateObject private var occurrences: IncidentOccurrencesProvider<Hang>
    @StateObject private var breakdown: IncidentBreakdownProvider
    @Environment(\.database) var database

    init(group: IncidentGroup<Hang>, breakdown: IncidentBreakdownProvider? = nil, range: IncidentRange = .year) {
        _occurrences = StateObject(wrappedValue: IncidentOccurrencesProvider(group: group, range: range))
        _breakdown = StateObject(
            wrappedValue: breakdown
                ?? IncidentBreakdownProvider(
                    deviceIDs: group.deviceIDs,
                    sessionIDs: group.sessionIDs
                )
        )
    }

    init(occurrences: IncidentOccurrencesProvider<Hang>) {
        _occurrences = StateObject(wrappedValue: occurrences)
        _breakdown = StateObject(
            wrappedValue: IncidentBreakdownProvider(
                deviceIDs: occurrences.group.deviceIDs,
                sessionIDs: occurrences.group.sessionIDs
            )
        )
    }

    var body: some View {
        let group = occurrences.group

        Group {
            if let error = occurrences.error {
                ErrorView(error: error) {
                    await occurrences.fetchIfNeeded(in: database)
                }
            } else if occurrences.records != nil, group.records.isEmpty {
                Placeholder(text: "No occurrences")
            } else {
                ScrollView {
                    if occurrences.records != nil {
                        content(group: group)
                            .transition(.opacity)
                    } else {
                        IncidentGroupPlaceholder(kind: .hang)
                            .transition(.opacity)
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
        .animation(.easeOut(duration: 0.2), value: occurrences.records == nil)
        .loadingInk(isLoading: occurrences.records == nil)
        .message($occurrences.message)
        .toolbarBackground(IncidentKind.hang.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .monospacedNavigationTitle(en: occurrences.name, divider: IncidentKind.hang.border)
        .task {
            await occurrences.fetchIfNeeded(in: database)
        }
        .task(id: group.records.map(\.id)) {
            if occurrences.records != nil {
                await breakdown.fetch(deviceIDs: group.deviceIDs, sessionIDs: group.sessionIDs, in: database)
            }
        }
    }

    private func content(group: IncidentGroup<Hang>) -> some View {
        IncidentSummaryView(
            summary: summary(group: group),
            records: group.records,
            row: { occurrenceRow($0, group: group) }
        )
        .exportToolbar(text: HangGroupExport(group: group).text, tint: .primary)
    }

    private func summary(group: IncidentGroup<Hang>) -> IncidentSummary {
        let comparison = occurrences.comparison(for: group)
        return IncidentSummary(
            kind: .hang,
            label: group.severity.label,
            message: group.peak.reason,
            group: group,
            breakdown: breakdown.value,
            cards: [
                comparison.occurrences(value: group.occurrencesText),
                comparison.longest(),
            ],
            stack: group.peak.stackTrace
        )
    }

    private func occurrenceRow(_ hang: Hang, group: IncidentGroup<Hang>) -> some View {
        NavigationLink {
            HangDetailView(hang: hang, group: group)
        } label: {
            HStack(spacing: .space8) {
                if let date = hang.date {
                    Text(verbatim: date.relativeString)
                        .font(.scoutRow)
                }

                Spacer()

                if let label = breakdown.value?.occurrenceLabel(record: hang) {
                    Text(verbatim: label)
                        .font(.scoutCaption)
                        .foregroundStyle(Color.textMuted)
                        .lineLimit(1)
                }
            }
            .lineLimit(1)
            .frame(maxHeight: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.solid)
    }
}

#Preview {
    NavigationStack {
        HangGroupDetailView(
            group: IncidentGroup(records: [
                .sample("Image Layout Pass", duration: 9.8, at: Date()),
                .sample("Image Layout Pass", duration: 4.6, at: Date().addingTimeInterval(-3600)),
            ]),
            breakdown: .init(.success(.sample), deviceIDs: [], sessionIDs: [])
        )
    }
    .environmentObject(Tint())
}
