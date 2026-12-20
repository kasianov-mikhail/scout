//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct VersionIncidentsView<Element: RecordDecodable & Incident, Destination: View>: View {
    @Environment(\.database) var database
    @StateObject var provider: VersionIncidentProvider<Element>

    @ViewBuilder let destination: (IncidentGroup<Element>) -> Destination

    var body: some View {
        content
            .animation(.easeOut(duration: 0.2), value: provider.records == nil)
            .loadingInk(isLoading: provider.records == nil)
            .navigationTitle(en: Element.kind.title)
            .inlineNavigationTitle(divider: nil)
            .fetchTask([provider])
    }

    @ViewBuilder
    private var content: some View {
        if let error = provider.error {
            ErrorView(error: error) {
                await provider.fetchAgain(in: database)
            }
        } else if let records = provider.records, records.isEmpty, provider.cursor == nil {
            Placeholder(text: "No \(Element.kind.pluralNoun) in \(provider.version)")
        } else {
            ScrollView {
                if let records = provider.records {
                    grid(records)
                } else {
                    IncidentList<Element, EmptyView, EmptyView>.Placeholder()
                }
            }
            .scrollIndicators(.hidden)
            .message($provider.message)
        }
    }

    private func grid(_ records: [Element]) -> some View {
        let groups = IncidentGroup.groups(from: records, hasMore: provider.cursor != nil)
            .sorted { $0.count > $1.count }
        let range = Date().trailingTwoWeeks

        return Section(rowEdges: .bottom) {
            summary(count: records.count, groups: groups.count)
                .padding(.bottom, .space12)
            Separator()

            IncidentGrid(count: groups.count) { index in
                let group = groups[index]

                NavigationLink {
                    destination(group)
                } label: {
                    IncidentTileView(
                        tile: IncidentTile(group: group, range: range),
                        side: index.isMultiple(of: 2) ? .leading : .trailing
                    )
                }
                .buttonStyle(.solid)
            }

            Separator()

            if let cursor = provider.cursor {
                PaginationFooter {
                    await provider.fetchMore(cursor: cursor, in: database)
                }
            }
        }
    }

    private func summary(count: Int, groups: Int) -> some View {
        let suffix = provider.cursor == nil ? "" : "+"
        let incidents = "\(count)\(suffix) \(Element.kind.noun(for: count))"
        let grouped = "\(groups)\(suffix) \(groups == 1 && suffix.isEmpty ? "group" : "groups")"

        return HStack(spacing: .space6) {
            Text(verbatim: provider.version)
                .font(.monoRowStrong)
                .fadingLine()

            (Text(verbatim: "· \(incidents) in \(grouped) · ")
                + Text(verbatim: Element.kind.captionName).foregroundColor(Element.kind.textColor)
                + Text(verbatim: " is today"))
                .font(.sansRow)
                .foregroundStyle(Color.textMuted)
                .fadingLine()
                .layoutPriority(1)
        }
    }
}

#Preview("Issues") {
    NavigationStack {
        VersionIncidentsView(provider: VersionIncidentProvider<Crash>(.samples, version: "3.2.0")) { group in
            CrashGroupDetailView(group: group)
        }
    }
    .environmentObject(Tint())
}
