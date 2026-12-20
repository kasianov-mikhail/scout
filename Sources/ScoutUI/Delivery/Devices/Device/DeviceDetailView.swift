//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct DeviceDetailView: View {
    @StateObject private var provider: DeviceDetailProvider

    @Environment(\.database) private var database

    init(device: DeviceSummary, range: IncidentRange = .week, provider: DeviceDetailProvider? = nil) {
        _provider = StateObject(wrappedValue: provider ?? DeviceDetailProvider(device: device, range: range))
    }

    var body: some View {
        Group {
            if let error = provider.error {
                ErrorView(error: error) {
                    await provider.fetchAgain(in: database)
                }
            } else {
                ScrollView {
                    if case .success(let detail) = provider.result {
                        content(detail)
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
        .navigationTitle(en: "Device")
        .inlineNavigationTitle(divider: nil)
        .task(id: provider.range) {
            await provider.fetchAgain(in: database)
        }
    }

    private func content(_ detail: DeviceDetail) -> some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            RangeStrip(selection: $provider.range, ranges: IncidentRange.allCases, title: \.title)

            subtitle(detail.summary)
                .padding(.top, .space4)
                .bottomSpacing(.space12, separator: Separator())
                .padding(.horizontal, .spaceGutter)

            stats(detail)
                .padding(.horizontal, .spaceGutter)

            SessionsSection(detail: detail, deviceID: provider.device.id)

            if !detail.history.isEmpty {
                Section(rowEdges: .vertical) {
                    Header(title: "History")
                    Separator()
                } content: {
                    ForEach(Array(detail.history.enumerated()), id: \.element.id) { index, event in
                        HistoryRow(event: event, isLast: index == detail.history.count - 1)
                    }
                }
            }

            Section {
                Header(title: "Activity", note: detail.activeDaysLabel)
                Separator()
            } content: {
                DeviceActivityChart(points: detail.activity, showsCounts: detail.range != .month)

                Text(verbatim: detail.activityCaption)
                    .font(.sansCaption)
                    .foregroundStyle(Color.textMuted)
                    .padding(.top, .space12)
            }

            Section {
                Header(title: "When it is used")
                Separator()
            } content: {
                UsageGrid(usage: detail.usage)

                Text(verbatim: detail.usageCaption)
                    .font(.sansCaption)
                    .foregroundStyle(Color.textMuted)
                    .padding(.top, .space12)
            }
        }
    }

    private func subtitle(_ summary: DeviceSummary) -> some View {
        Text(verbatim: "\(summary.modelName) · \(summary.osVersion) · seen \(summary.lastSeen.relativeString)")
            .font(.sansRow)
            .foregroundStyle(Color.textMuted)
            .lineLimit(2)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
