//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct ModelDetailView: View {
    @StateObject private var provider: ModelDetailProvider
    @State private var sort = ModelDeviceSort()

    @Environment(\.database) private var database

    init(model: String?, range: IncidentRange = .week, activities: [DeviceActivity]? = nil, provider: ModelDetailProvider? = nil) {
        _provider = StateObject(
            wrappedValue: provider ?? ModelDetailProvider(model: model, range: range, activities: activities)
        )
    }

    var body: some View {
        Group {
            if let error = provider.error {
                ErrorView(error: error) {
                    await provider.fetchAgain(in: database)
                }
            } else if case .success(let detail) = provider.result, detail.devices.isEmpty {
                VStack(spacing: 0) {
                    RangeStrip(selection: $provider.range, ranges: IncidentRange.allCases, title: \.title)

                    ScoutUI.Placeholder(
                        text: "No devices",
                        systemImage: "iphone.gen3",
                        description: "Devices appear here once this model reports a session"
                    )
                }
            } else {
                ScrollView {
                    if case .success(let detail) = provider.result {
                        content(detail)
                            .transition(.opacity)
                    } else {
                        Placeholder(range: $provider.range, sort: $sort)
                            .transition(.opacity)
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
        .animation(.easeOut(duration: 0.2), value: provider.isLoading)
        .loadingInk(isLoading: provider.isLoading)
        .navigationTitle(en: provider.modelName)
        .inlineNavigationTitle(divider: nil)
        .task(id: provider.range) {
            await provider.load(in: database)
        }
    }

    private func content(_ detail: ModelDetail) -> some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            RangeStrip(selection: $provider.range, ranges: IncidentRange.allCases, title: \.title)

            subtitle(detail)
                .padding(.top, .space4)
                .padding(.bottom, .space12)
                .padding(.horizontal, .spaceGutter)

            if !detail.osVersions.isEmpty {
                Section(rowEdges: .bottom) {
                    Header(title: "OS Versions")
                    Separator()
                } content: {
                    ProportionBar(
                        items: detail.osVersions,
                        color: { index, _ in deviceOSColor(index) },
                        share: { Double($0.percentage) / 100 }
                    )
                    .padding(.bottom, .space6)

                    ForEach(Array(detail.osVersions.enumerated()), id: \.element.id) { index, osVersion in
                        OSVersionRow(
                            osVersion: osVersion,
                            color: deviceOSColor(index),
                            showsDivider: index < detail.osVersions.count - 1
                        )
                    }
                }
            }

            Section(rowEdges: .vertical) {
                Header(title: "Devices")
            } content: {
                ModelDeviceHeader(sort: $sort)

                ForEach(sort.sorted(detail.devices)) { device in
                    NavigationLink {
                        DeviceDetailView(device: device, range: provider.range)
                    } label: {
                        ModelDeviceRow(device: device, maxSessions: detail.maxSessions)
                    }
                    .buttonStyle(.solid)
                }
            }
        }
    }

    private func subtitle(_ detail: ModelDetail) -> some View {
        (Text(verbatim: "\(detail.deviceCount) \(detail.deviceCount == 1 ? "device" : "devices") · \(detail.sessionCount.compact) sessions · ")
            + Text(verbatim: "\(detail.crashCount)").foregroundColor(detail.crashCount > 0 ? .textDanger : Color.textMuted).font(.sansRowStrong)
            + Text(verbatim: " \(detail.crashCount == 1 ? "crash" : "crashes")"))
            .font(.sansRow)
            .foregroundStyle(Color.textMuted)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct ModelDeviceSort {
    enum Column: String {
        case lastSeen = "LAST SEEN"
        case sessions = "SESSIONS"
        case os = "OS"
        case crashes = "CRASHES"
    }

    private(set) var column = Column.lastSeen
    private(set) var isDescending = true

    mutating func select(_ column: Column) {
        isDescending = self.column != column || !isDescending
        self.column = column
    }

    func sorted(_ devices: [DeviceSummary]) -> [DeviceSummary] {
        devices.sorted { first, second in
            let (lhs, rhs) = isDescending ? (second, first) : (first, second)

            switch column {
            case .lastSeen:
                return lhs.lastSeen < rhs.lastSeen
            case .sessions:
                return lhs.sessions < rhs.sessions
            case .os:
                return lhs.osVersion.compare(rhs.osVersion, options: .numeric) == .orderedAscending
            case .crashes:
                return lhs.crashes < rhs.crashes
            }
        }
    }
}

#Preview("Model") {
    NavigationStack {
        ModelDetailView(
            model: "iPhone16,1",
            provider: .init(.success(.sample), model: "iPhone16,1")
        )
    }
}

#Preview("Model loading") {
    NavigationStack {
        ScrollView {
            ModelDetailView.Placeholder(range: .constant(.week), sort: .constant(.init()))
        }
        .scrollIndicators(.hidden)
        .navigationTitle(en: "iPhone 15 Pro")
        .inlineNavigationTitle(divider: nil)
    }
}
