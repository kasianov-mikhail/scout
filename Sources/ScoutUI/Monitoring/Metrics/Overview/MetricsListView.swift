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
    @StateObject var provider = MetricsListProvider()

    @Environment(\.database) private var database

    var body: some View {
        Group {
            if let error = provider.error {
                ErrorView(description: Text(verbatim: error.localizedDescription)) {
                    await provider.load(in: database)
                }
            } else if case .success(let tiles) = provider.result, tiles.isEmpty {
                VStack(spacing: 0) {
                    RangeStrip(selection: $provider.range, ranges: MetricRange.allCases, title: \.title)

                    SectionGap()
                        .padding(.top, .space8)

                    ScoutUI.Placeholder(
                        text: "No metrics",
                        systemImage: "chart.bar",
                        description: "Metrics appear here once your app records data",
                        code: """
                            Counter(label: "api_calls")
                                .increment()
                            """
                    )
                }
            } else {
                ScrollView {
                    if case .success(let tiles) = provider.result {
                        content(tiles)
                            .transition(.opacity)
                    } else {
                        Placeholder(range: $provider.range)
                            .transition(.opacity)
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
        .animation(.easeOut(duration: 0.2), value: provider.isLoading)
        .loadingInk(isLoading: provider.isLoading)
        .navigationTitle(en: "Metrics")
        .inlineNavigationTitle(divider: nil)
        .task(id: provider.range) {
            await provider.load(in: database)
        }
    }

    private func content(_ tiles: [MetricTile]) -> some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            RangeStrip(selection: $provider.range, ranges: MetricRange.allCases, title: \.title)
                .padding(.horizontal, -.gutter)

            SectionGap()
                .padding(.top, .space8)
                .padding(.horizontal, -.gutter)

            grid(tiles)
        }
        .padding(.horizontal, .gutter)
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
