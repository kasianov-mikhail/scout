//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import SwiftUI

struct MetricsListView: View {
    @ObservedObject var provider: MetricsListProvider

    @Environment(\.database) private var database

    var body: some View {
        TimelineView(.periodic(from: Date().startOfDay, by: 86_400)) { context in
            overview
                .animation(provider.isLoading ? nil : .easeOut(duration: 0.2), value: provider.isLoading)
                .loadingInk(isLoading: provider.isLoading)
                .task(id: provider.range) {
                    await provider.fetchAgain(in: database)
                }
                .id(context.date.startOfDay)
        }
        .navigationTitle(en: "Metrics")
        .inlineNavigationTitle(divider: nil)
    }

    @ViewBuilder
    private var overview: some View {
        if let tiles = provider.tiles {
            ScrollView {
                if tiles.isEmpty {
                    VStack(spacing: 0) {
                        RangeStrip(selection: $provider.range, ranges: MetricRange.allCases, title: \.title)
                        refreshError.padding(.horizontal, .spaceGutter)
                        Empty()
                    }
                } else {
                    content(tiles)
                }
            }
            .scrollIndicators(.hidden)
            .transition(.opacity)
        } else if let error = provider.error {
            VStack(spacing: 0) {
                RangeStrip(selection: $provider.range, ranges: MetricRange.allCases, title: \.title)
                ErrorView(error: error) {
                    await provider.fetchAgain(in: database)
                }
            }
        } else {
            ScrollView {
                Placeholder(range: $provider.range)
            }
            .scrollIndicators(.hidden)
            .transition(.opacity)
        }
    }

    @ViewBuilder
    private var refreshError: some View {
        if let error = provider.refreshError {
            ErrorRow(description: error.localizedDescription) {
                await provider.fetchAgain(in: database)
            }
        }
    }

    private func content(_ tiles: [MetricTile]) -> some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            RangeStrip(selection: $provider.range, ranges: MetricRange.allCases, title: \.title)
                .padding(.horizontal, -.spaceGutter)

            refreshError

            SectionGap()
                .padding(.top, .space12)
                .padding(.horizontal, -.spaceGutter)

            grid(tiles)
        }
        .padding(.horizontal, .spaceGutter)
    }

    private func grid(_ tiles: [MetricTile]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(stride(from: 0, to: tiles.count, by: 2)), id: \.self) { index in
                HStack(spacing: 0) {
                    tile(tiles[index], isLeading: true)

                    if index + 1 < tiles.count {
                        tile(tiles[index + 1], isLeading: false)
                    } else {
                        Color.clear
                            .frame(maxWidth: .infinity)
                            .frame(height: 0)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
    }

    private func tile(_ tile: MetricTile, isLeading: Bool) -> some View {
        NavigationLink {
            MetricDetailView(name: tile.name, telemetry: tile.telemetry, range: provider.range)
        } label: {
            MetricTileView(tile: tile, isLeading: isLeading)
        }
        .buttonStyle(.solid)
    }
}

#Preview("Metrics") {
    NavigationStack {
        MetricsListView(provider: MetricsListProvider(.success(MetricTile.samples)))
    }
}

#Preview("Metrics loading") {
    NavigationStack {
        MetricsListView(provider: MetricsListProvider())
    }
}

#Preview("Metrics empty") {
    NavigationStack {
        MetricsListView(provider: MetricsListProvider(.success([])))
    }
}
