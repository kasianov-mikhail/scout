//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

extension NetworkRange {
    var currentRowHeight: CGFloat {
        switch self {
        case .today, .week, .year:
            .rowRegular
        case .yesterday, .month:
            .rowTable
        }
    }
}

struct NetworkEndpointView: View {
    let name: String
    let initialRange: NetworkRange

    @Environment(\.database) private var database

    @State private var range: NetworkRange
    @StateObject var provider: NetworkProvider

    init(name: String, initialRange: NetworkRange, overview: NetworkProvider? = nil) {
        self.name = name
        self.initialRange = initialRange
        _range = State(initialValue: initialRange)
        _provider = StateObject(wrappedValue: NetworkProvider(endpoint: name, range: initialRange, overview: overview))
    }

    var body: some View {
        content
            .animation(.easeOut(duration: 0.2), value: provider.isLoading)
            .loadingInk(isLoading: provider.isLoading)
            .navigationTitle(en: "Endpoint")
            .inlineNavigationTitle()
            .task(id: range) {
                await provider.follow(range, in: database)
            }
    }

    @ViewBuilder
    private var content: some View {
        if let error = provider.error {
            ErrorView(error: error) {
                await provider.fetchAgain(in: database)
            }
        } else if isEmpty {
            VStack(spacing: 0) {
                RangeStrip(selection: $range, ranges: ranges, title: \.detailTitle)

                ScoutUI.Placeholder(
                    text: "No requests",
                    systemImage: "network",
                    description: "No requests have been recorded for this endpoint in this period"
                )
            }
        } else {
            ScrollView {
                if case .success(let report) = provider.result {
                    list(report)
                        .transition(.opacity)
                } else {
                    Placeholder(range: $range, ranges: ranges)
                        .transition(.opacity)
                }
            }
            .scrollIndicators(.hidden)
        }
    }

    private var isEmpty: Bool {
        guard case .success(let report) = provider.result else {
            return false
        }
        let rows = report.rows(name: name, range: provider.query.range, component: range.pointComponent)
        return !rows.contains { $0.requests > 0 }
    }

    private var ranges: [NetworkRange] {
        NetworkRange.allCases.filter { $0 >= initialRange }
    }

    private func list(_ report: NetworkReport) -> some View {
        let rows = report.rows(name: name, range: provider.query.range, component: range.pointComponent)
        let endpoint = report.endpoint(name: name, range: provider.query.range) ?? NetworkEndpoint(name: name, requests: 0, successRate: nil, p99: nil)
        let maxRequests = rows.map(\.requests).max() ?? 0
        let component = range.pointComponent
        let label: NetworkLedgerLabel =
            switch range {
            case .today, .yesterday:
                .hour
            case .week:
                .weekday
            case .month:
                .monthDay
            case .year:
                .month
            }

        return LazyVStack(alignment: .leading, spacing: 0) {
            RangeStrip(selection: $range, ranges: ranges, title: \.detailTitle)
                .padding(.horizontal, -.gutter)

            NetworkEndpointHeader(endpoint: endpoint, descriptor: range.descriptor)

            SectionGap()
                .padding(.horizontal, -.gutter)

            NetworkLedgerHeader(primary: component.networkTitle)

            ForEach(rows) { row in
                NavigationLink {
                    destination(row, component: component)
                } label: {
                    NetworkLedgerRowView(
                        row: row,
                        maxRequests: maxRequests,
                        label: label,
                        component: component,
                        showsDivider: row.id != rows.last?.id,
                        height: row.isCurrent ? range.currentRowHeight : .rowTable
                    )
                }
                .buttonStyle(.solid)
            }
        }
        .padding(.horizontal, .gutter)
    }

    @ViewBuilder
    private func destination(_ row: NetworkLedgerRow, component: Calendar.Component) -> some View {
        switch component {
        case .hour:
            NetworkHourView(name: name, date: row.date)
        case .day:
            NetworkDayView(name: name, date: row.date)
        case .month:
            NetworkMonthView(name: name, month: row.date)
        default:
            EmptyView()
        }
    }
}

#Preview("Endpoint") {
    NavigationStack {
        NetworkEndpointView(name: NetworkEndpoint.samples[2].name, initialRange: .today, overview: NetworkProvider(.success(.sample)))
    }
}

#Preview("Endpoint loading") {
    NavigationStack {
        NetworkEndpointView(name: NetworkEndpoint.samples[2].name, initialRange: .today)
    }
}

#Preview("Endpoint empty") {
    NavigationStack {
        NetworkEndpointView(name: NetworkEndpoint.samples[2].name, initialRange: .today, overview: NetworkProvider(.success(NetworkReport(series: [], bucket: .hour))))
    }
}
