//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import Scout
import SwiftUI

struct ScreensView: View {
    @Environment(\.database) private var database

    @State private var period = NetworkRange.today
    @State private var isDescending = true
    @State private var result: ProviderResult<[ScreenViewCount]>?

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                RangeStrip(selection: $period, ranges: [.today, .yesterday, .week, .month], title: \.title)
                    .padding(.horizontal, -.spaceGutter)

                content
            }
            .padding(.horizontal, .spaceGutter)
        }
        .scrollIndicators(.hidden)
        .navigationTitle(en: "Screens")
        .inlineNavigationTitle(divider: nil)
        .task(id: period) {
            await load(period)
        }
    }

    @ViewBuilder private var content: some View {
        switch result {
        case nil:
            RingIndicator()
                .frame(maxWidth: .infinity)
                .padding(.vertical, .space24)
                .accessibilityLabel(Text(verbatim: "Loading"))
        case .success(let screens) where screens.isEmpty:
            Placeholder(text: "No screen views", systemImage: "rectangle.on.rectangle", description: "No views were recorded for this period.")
                .frame(maxWidth: .infinity)
                .padding(.top, .space24)
        case .success(let screens):
            table(screens)
        case .failure(let error):
            ErrorView(description: error.localizedDescription) {
                await load(period)
            }
        }
    }

    private func table(_ screens: [ScreenViewCount]) -> some View {
        let total = screens.reduce(0) { $0 + $1.count }
        let count = screens.count
        let label = count == 1 ? "screen" : "screens"
        let maximum = screens.first?.count ?? 1
        let rows = isDescending ? screens : screens.sorted { $0.count < $1.count }

        return VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: "\(formattedScreenViews(total)) views across \(count) \(label)")
                .font(.sansRow)
                .foregroundStyle(Color.textMuted)
                .padding(.top, .space4)
                .padding(.bottom, .space12)

            SectionGap()
                .padding(.horizontal, -.spaceGutter)

            HStack(spacing: .space8) {
                Button {
                    isDescending.toggle()
                } label: {
                    ColumnHeader(title: isDescending ? "VIEWS ↓" : "VIEWS ↑", color: .textLink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .frame(height: .rowRegular)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: "VIEWS"))
                .accessibilityValue(Text(verbatim: isDescending ? "Descending" : "Ascending"))

                ColumnHeader(title: "TIME")
                    .frame(width: 48, alignment: .trailing)
                ColumnHeader(title: "EXITS")
                    .frame(width: 44, alignment: .trailing)
            }

            Separator()

            ForEach(rows) { screen in
                screenRow(screen, maximum: maximum)
            }
        }
    }

    private func screenRow(_ screen: ScreenViewCount, maximum: Double) -> some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: .space4) {
                Label {
                    Text(verbatim: screen.name)
                        .font(.sansRowStrong)
                        .fadingLine()
                } icon: {
                    Image(systemName: "iphone")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(Color.textOnFill)
                        .frame(width: 16, height: 16)
                        .background(Color.fillSession, in: RoundedRectangle(cornerRadius: .radiusBar))
                }

                HStack(spacing: .space8) {
                    GeometryReader { proxy in
                        RoundedRectangle(cornerRadius: .radiusBar)
                            .fill(Color.surfaceSkeleton)
                            .frame(width: proxy.size.width * screen.count / maximum)
                            .overlay(alignment: .leading) {
                                Text(verbatim: formattedScreenViews(screen.count))
                                    .font(.monoValue)
                                    .fixedSize()
                                    .padding(.leading, .space4)
                            }
                    }
                    .frame(height: 20)

                    Text(verbatim: "—")
                        .frame(width: 48, alignment: .trailing)
                    Text(verbatim: "—")
                        .frame(width: 44, alignment: .trailing)
                }
                .font(.monoValue)
            }
            .frame(height: .rowChart)

            Separator()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(screen.name), \(formattedScreenViews(screen.count)) views"))
    }

    private func load(_ period: NetworkRange) async {
        result = nil
        let query = LifecycleSeriesQuery(name: Screen.recordType, bucket: period.bucket, range: period.range())

        do {
            let series = try await database.lifecycleSeries(matching: query)
            guard !Task.isCancelled, self.period == period else {
                return
            }

            result = .success(ScreenViewCount.list(from: series))
        } catch {
            guard !Task.isCancelled, self.period == period else {
                return
            }

            result = .failure(error)
        }
    }
}

private struct ScreenViewCount: Identifiable {
    let name: String
    let count: Double

    var id: String { name }

    static func list(from series: [MetricSeries]) -> [ScreenViewCount] {
        var counts: [String: Double] = [:]
        for item in series {
            guard let name = item.category, !name.isEmpty else {
                continue
            }

            counts[name, default: 0] += item.points.reduce(0) { $0 + $1.value }
        }

        return counts.filter { $0.value.isFinite && $0.value > 0 }
            .map { ScreenViewCount(name: $0.key, count: $0.value) }
            .sorted { $0.count == $1.count ? $0.name < $1.name : $0.count > $1.count }
    }
}

private func formattedScreenViews(_ count: Double) -> String {
    count.formatted(.number.precision(.fractionLength(0)).locale(Locale(identifier: "en_US")))
}
