//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct VersionIncidentsView<Element: RecordDecodable & Incident, Destination: View>: View {
    let issuesTitle: String
    let days: [DailyCount]

    @Environment(\.database) var database
    @StateObject var provider: VersionIncidentProvider<Element>

    @ViewBuilder let destination: (IncidentGroup<Element>) -> Destination

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Section {
                    IncidentTrendChart(kind: Element.kind, days: days)
                }

                if let records = provider.records {
                    IncidentIssuesSection(
                        title: issuesTitle,
                        groups: IncidentGroup.groups(from: records, hasMore: provider.cursor != nil),
                        destination: destination
                    )

                    if let cursor = provider.cursor {
                        PaginationFooter {
                            await provider.fetchMore(cursor: cursor, in: database)
                        }
                        .padding(.horizontal, .spaceGutter)
                    }
                } else if let error = provider.error {
                    ErrorRow(description: error.localizedDescription) {
                        await provider.fetchAgain(in: database)
                    }
                    .padding(.horizontal, .spaceGutter)
                } else {
                    RingIndicator()
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, .space12)
                }
            }
        }
        .scrollIndicators(.hidden)
        .navigationTitle(en: Element.kind.title)
        .largeNavigationTitle()
        .message($provider.message)
        .fetchTask([provider])
    }
}

private struct IncidentIssuesSection<Element: Incident, Destination: View>: View {
    let title: String
    let groups: [IncidentGroup<Element>]
    @ViewBuilder let destination: (IncidentGroup<Element>) -> Destination

    @ViewBuilder
    var body: some View {
        if !groups.isEmpty {
            Section(rowEdges: .vertical) {
                Header(title: title)
                Separator()
            } content: {
                LazyVStack(spacing: 0) {
                    ForEach(groups) { group in
                        issueRow(group)
                    }
                }
            }
        }
    }

    private func issueRow(_ group: IncidentGroup<Element>) -> some View {
        VStack(spacing: 0) {
            NavigationLink {
                destination(group)
            } label: {
                HStack(spacing: .space8) {
                    Text(verbatim: group.name)
                        .font(.monoEventName)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fadingEdge(width: 28)

                    CountBadge(
                        count: group.count,
                        suffix: group.countSuffix,
                        color: Element.kind.color
                    )
                }
                .lineLimit(1)
                .frame(height: .rowRegular)
                .contentShape(.rect)
            }
            .buttonStyle(.solid)

            if group.id != groups.last?.id {
                Separator()
            }
        }
    }
}

#Preview("Issues") {
    NavigationStack {
        VersionIncidentsView(
            issuesTitle: "Top crash issues",
            days: VersionTrend.sample.crashes,
            provider: VersionIncidentProvider<Crash>(.samples, version: "3.2.0")
        ) { group in
            CrashGroupDetailView(group: group)
        }
    }
    .environmentObject(Tint())
}
