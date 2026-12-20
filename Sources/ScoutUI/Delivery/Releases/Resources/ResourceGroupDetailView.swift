//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct ResourceGroupDetailView: View {
    @StateObject private var occurrences: IncidentOccurrencesProvider<ResourceException>
    @StateObject private var breakdown: IncidentBreakdownProvider
    @Environment(\.database) var database

    init(group: IncidentGroup<ResourceException>, breakdown: IncidentBreakdownProvider? = nil, range: IncidentRange = .year) {
        _occurrences = StateObject(wrappedValue: IncidentOccurrencesProvider(group: group, range: range))
        _breakdown = StateObject(
            wrappedValue: breakdown
                ?? IncidentBreakdownProvider(
                    deviceIDs: group.deviceIDs,
                    sessionIDs: group.sessionIDs
                )
        )
    }

    init(occurrences: IncidentOccurrencesProvider<ResourceException>) {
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
                        IncidentGroupPlaceholder(kind: .resource, resourceKind: group.records.first?.resourceKind)
                            .transition(.opacity)
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
        .animation(.easeOut(duration: 0.2), value: occurrences.records == nil)
        .loadingInk(isLoading: occurrences.records == nil)
        .message($occurrences.message)
        .toolbarBackground(IncidentKind.resource.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .monospacedNavigationTitle(en: occurrences.name, divider: IncidentKind.resource.border)
        .task {
            await occurrences.fetchIfNeeded(in: database)
        }
        .task(id: group.records.map(\.id)) {
            if occurrences.records != nil {
                await breakdown.fetch(deviceIDs: group.deviceIDs, sessionIDs: group.sessionIDs, in: database)
            }
        }
    }

    private func content(group: IncidentGroup<ResourceException>) -> some View {
        IncidentSummaryView(
            summary: summary(group: group),
            records: group.records,
            row: { occurrenceRow($0, group: group) }
        )
    }

    private func summary(group: IncidentGroup<ResourceException>) -> IncidentSummary {
        let comparison = occurrences.comparison(for: group)
        let heaviest = group.heaviest
        return IncidentSummary(
            kind: .resource,
            label: "Resource · MetricKit",
            message: heaviest.reason,
            group: group,
            breakdown: breakdown.value,
            cards: [
                comparison.occurrences(value: group.occurrencesText),
                comparison.peak(),
            ],
            stack: heaviest.stackTrace
        )
    }

    private func occurrenceRow(_ resource: ResourceException, group: IncidentGroup<ResourceException>) -> some View {
        NavigationLink {
            ResourceDetailView(resource: resource, group: group)
        } label: {
            HStack(spacing: .space8) {
                if let date = resource.date {
                    Text(verbatim: date.relativeString)
                        .font(.scoutRow)
                }

                Spacer()

                if let label = breakdown.value?.occurrenceLabel(record: resource) {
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

extension IncidentGroup where Element == ResourceException {
    fileprivate var heaviest: ResourceException {
        records.max { $0.amount < $1.amount } ?? representative
    }
}

extension ResourceException {
    fileprivate var amount: Double {
        ResourceAmount(reason: reason)?.value ?? 0
    }
}

#Preview {
    NavigationStack {
        ResourceGroupDetailView(
            group: IncidentGroup(records: [ResourceException].samples.filter { $0.resourceKind == .cpu }),
            breakdown: .init(.success(.sample), deviceIDs: [], sessionIDs: [])
        )
    }
    .environmentObject(Tint())
}
