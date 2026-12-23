//
// Copyright 2025 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct ActivityView: View {
    @ObservedObject var activity: ActivityProvider

    @State private var metric = ActivityPeriod.daily

    @Environment(\.database) private var database

    var body: some View {
        Group {
            if let error = activity.error {
                ErrorView(error: error) {
                    await activity.fetchAgain(in: database)
                }
            } else {
                ScrollView {
                    if case .success(let points) = activity.result {
                        content(points: points).transition(.opacity)
                    } else {
                        Placeholder().transition(.opacity)
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
        .animation(.easeOut(duration: 0.2), value: activity.isLoading)
        .loadingInk(isLoading: activity.isLoading)
        .task {
            if DevelopmentDataFill.isEnabled {
                await activity.fetchIfNeeded(in: database)
            } else {
                await activity.fetchLatest(in: database)
            }
        }
        .navigationTitle(en: "Active users")
        .inlineNavigationTitle(divider: nil)
    }

    private func content(points: [ActivityPoint]) -> some View {
        let series = ActivitySeries(points: points, metric: metric, now: Date())

        return LazyVStack(alignment: .leading, spacing: 0) {
            Section {
                ActivityMetricTabs(series: series, selection: $metric)

                ActivityChart(series: series)
                    .padding(.top, .space16)

                ActivityStickiness(series: series)
                    .padding(.top, .space12)
            }

            Section(rowEdges: .vertical) {
                Header(title: "Per day", note: "vs day before")
                Separator()
            } content: {
                ForEach(series.rows) { row in
                    ActivityDayRow(row: row)
                }
            }
        }
    }
}

private struct ActivityStickiness: View {
    let series: ActivitySeries

    var body: some View {
        HStack(spacing: 0) {
            Text(verbatim: "Stickiness ")

            Text(verbatim: series.stickinessLabel)
                .font(.sansCaptionStrong)
                .foregroundStyle(Color.textPrimary)

            Text(verbatim: " · a monthly user comes \(series.daysPerMonthLabel) days a month")
        }
        .font(.sansCaption)
        .foregroundStyle(Color.textMuted)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("Activity") {
    NavigationStack {
        ActivityView(activity: ActivityProvider(.success(ActivityPoint.samples)))
    }
}

#Preview("Loading") {
    NavigationStack {
        ActivityView(activity: ActivityProvider())
    }
}
