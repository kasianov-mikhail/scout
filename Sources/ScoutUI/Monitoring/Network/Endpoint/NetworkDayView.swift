//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import SwiftUI

struct NetworkDayView: View {
    let name: String
    let date: Date

    @Environment(\.database) private var database
    @State private var sort = NetworkColumnSort(column: .date)
    @StateObject var provider: NetworkProvider

    init(name: String, date: Date, result: ProviderResult<NetworkReport>? = nil) {
        self.name = name
        self.date = date
        _provider = StateObject(wrappedValue: NetworkProvider(result, query: NetworkQuery(day: date, name: name)))
    }

    var body: some View {
        content
            .animation(.easeOut(duration: 0.2), value: provider.isLoading)
            .loadingInk(isLoading: provider.isLoading)
            .navigationTitle(en: "Endpoint")
            .inlineNavigationTitle()
            .task(id: provider.query) {
                await provider.fetchIfNeeded(in: database)
            }
    }

    @ViewBuilder
    private var content: some View {
        if let error = provider.error {
            ErrorView(error: error) {
                await provider.fetchAgain(in: database)
            }
        } else if isEmpty {
            Placeholder(
                text: "No requests",
                systemImage: "network",
                description: "No requests have been recorded for this endpoint on this day"
            )
        } else {
            ScrollView {
                if case .success(let report) = provider.result {
                    list(report).transition(.opacity)
                } else {
                    NetworkLedgerPlaceholder(title: title, primary: "HOUR", sort: sort).transition(.opacity)
                }
            }
            .scrollIndicators(.hidden)
        }
    }

    private var isEmpty: Bool {
        guard case .success(let report) = provider.result else {
            return false
        }
        let rows = report.rows(name: name, range: provider.query.range, component: .hour)
        return !rows.contains { $0.requests > 0 }
    }

    private var title: String {
        DateFormatter.networkDayLabel.string(from: date)
    }

    private func list(_ report: NetworkReport) -> some View {
        let rows = report.rows(name: name, range: provider.query.range, component: .hour)
        let endpoint = report.endpoint(name: name, range: provider.query.range) ?? NetworkEndpoint(name: name, requests: 0, successRate: nil, p99: nil)
        let maxRequests = rows.map(\.requests).max() ?? 0

        return LazyVStack(alignment: .leading, spacing: 0) {
            ListTitle(title: title)

            NetworkEndpointHeader(endpoint: endpoint, descriptor: "on " + DateFormatter.networkDayFull.string(from: date))

            SectionGap()
                .padding(.horizontal, -.spaceGutter)

            NetworkSortedTable(primary: "HOUR", sort: $sort, sortedRows: { $0.sorted(rows) }) { row, showsDivider in
                NavigationLink {
                    NetworkHourView(name: name, date: row.date)
                } label: {
                    NetworkLedgerRowView(
                        row: row,
                        maxRequests: maxRequests,
                        label: .hour,
                        component: .hour,
                        showsDivider: showsDivider
                    )
                }
                .buttonStyle(.solid)
            }
        }
        .padding(.horizontal, .spaceGutter)
    }
}

#Preview("Day") {
    NavigationStack {
        NetworkDayView(name: NetworkEndpoint.samples[2].name, date: .now, result: .success(.sample(day: .now)))
    }
}

#Preview("Day loading") {
    NavigationStack {
        NetworkDayView(name: NetworkEndpoint.samples[2].name, date: .now)
    }
}
