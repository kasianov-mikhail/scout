//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct IncidentList<Element: RecordDecodable & Incident, Destination: View, EmptyContent: View>: View {
    @ObservedObject var provider: IncidentTilesProvider<Element>
    @ViewBuilder let empty: (Binding<IncidentRange>) -> EmptyContent

    @ViewBuilder let destination: (IncidentTally, IncidentRange) -> Destination

    @Environment(\.database) private var database

    var body: some View {
        content
            .animation(.easeOut(duration: 0.2), value: provider.result == nil)
            .loadingInk(isLoading: provider.result == nil)
            .navigationTitle(en: Element.kind.title)
            .inlineNavigationTitle(divider: nil)
            .tint(Color.textPrimary)
            .message($provider.message)
            .task(id: provider.range) {
                await provider.fetchAgain(in: database)
            }
    }

    @ViewBuilder
    private var content: some View {
        if let error = provider.error {
            ErrorView(error: error) {
                await provider.fetchAgain(in: database)
            }
        } else if case .success(let tiles) = provider.result, tiles.isEmpty {
            VStack(spacing: 0) {
                RangeStrip(selection: $provider.range, ranges: IncidentRange.allCases, title: \.title)

                empty($provider.range)
            }
        } else {
            ScrollView {
                if case .success(let tiles) = provider.result {
                    list(tiles)
                        .transition(.opacity)
                } else {
                    Placeholder(range: $provider.range)
                        .transition(.opacity)
                }
            }
            .scrollIndicators(.hidden)
        }
    }

    private func list(_ tiles: [IncidentTile<Element>]) -> some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            RangeStrip(selection: $provider.range, ranges: IncidentRange.allCases, title: \.title)
                .padding(.horizontal, -.spaceGutter)

            summary(tiles)
                .padding(.top, .space4)
                .frame(maxWidth: .infinity, alignment: .leading)

            SummaryDivider()

            IncidentGrid(count: tiles.count) { index in
                let tile = tiles[index]

                NavigationLink {
                    destination(tile.tally, provider.range)
                } label: {
                    IncidentTileView(
                        tile: tile,
                        side: index.isMultiple(of: 2) ? .leading : .trailing
                    )
                }
                .buttonStyle(.solid)
            }
        }
        .padding(.horizontal, .spaceGutter)
    }

    struct SummaryDivider: View {
        var body: some View {
            Group {
                if Element.kind == .crash {
                    Separator()
                } else {
                    SectionGap()
                        .padding(.horizontal, -.spaceGutter)
                }
            }
            .padding(.top, .space12)
        }
    }

    private func summary(_ tiles: [IncidentTile<Element>]) -> some View {
        let count = tiles.map(\.count).reduce(0, +)
        let groups = tiles.count

        return
            (Text(verbatim: "\(count) \(Element.kind.noun(for: count)) in \(groups) \(groups == 1 ? "group" : "groups") · ")
            + Text(verbatim: Element.kind.captionName).foregroundColor(Element.kind.textColor)
            + Text(verbatim: " is today"))
            .font(.sansRow)
            .foregroundStyle(Color.textMuted)
    }
}

extension IncidentKind {
    func noun(for count: Int) -> String {
        count == 1 ? noun : pluralNoun
    }
}
