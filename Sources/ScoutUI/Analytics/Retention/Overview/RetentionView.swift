//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct RetentionView: View {
    @ObservedObject var provider: RetentionProvider

    @State private var day = RetentionDay.day7

    @Environment(\.database) private var database

    var body: some View {
        Group {
            if let error = provider.error {
                ErrorView(error: error) {
                    await provider.fetchAgain(in: database)
                }
            } else {
                ScrollView {
                    if case .success(let cohorts) = provider.result {
                        if cohorts.isEmpty {
                            Empty()
                                .transition(.opacity)
                        } else {
                            content(cohorts: cohorts)
                                .transition(.opacity)
                        }
                    } else {
                        Placeholder(day: $day)
                            .transition(.opacity)
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
        .animation(.easeOut(duration: 0.2), value: provider.isLoading)
        .loadingInk(isLoading: provider.isLoading)
        .fetchTask([provider])
        .navigationTitle(en: "Retention")
        .inlineNavigationTitle(divider: nil)
    }

    private func subtitle(overview: RetentionOverview) -> String {
        let count = overview.maturedCount(day: day)
        guard count > 0 else {
            return "people kept"
        }
        return count == 1 ? "people kept · 1 week" : "people kept · \(count) weeks"
    }

    private func content(cohorts: [RetentionCohort]) -> some View {
        let overview = RetentionOverview(cohorts: cohorts)
        let isPending = overview.maturedCount(day: day) == 0

        return LazyVStack(alignment: .leading, spacing: 0) {
            RetentionHero(value: isPending ? "—" : overview.keptLabel(day: day), subtitle: subtitle(overview: overview))
                .padding(.horizontal, .spaceGutter)

            RetentionDayTabs(overview: overview, day: $day)
                .padding(.horizontal, .spaceGutter)
                .zIndex(1)

            if isPending {
                Empty.Message(day: day, availableDate: overview.firstPendingDate(day: day, now: .now))
                    .padding(.horizontal, .spaceGutter)
                    .padding(.vertical, .space24)
            }

            Section(rowEdges: .vertical) {
                Header(title: "Kept per install week", note: "day \(day.rawValue)")
                Separator()
            } content: {
                ForEach(Array(overview.weeks.enumerated()), id: \.element.id) { index, cohort in
                    NavigationLink {
                        RetentionCohortDetailView(cohort: cohort, cohorts: cohorts)
                    } label: {
                        RetentionWeekRow(
                            week: RetentionWeek(cohort: cohort, day: day),
                            maxInstalls: overview.maxInstalls,
                            showsDivider: index < overview.weeks.count - 1
                        )
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.solid)
                }
            }
        }
    }
}

#if DEBUG
    @available(iOS 18.0, macOS 15.0, *)
    #Preview("Retention", traits: .modifier(DemoPreviewModifier())) {
        @Previewable @StateObject var provider = RetentionProvider()

        NavigationStack {
            RetentionView(provider: provider)
        }
    }
#endif

#Preview("Loading") {
    NavigationStack {
        RetentionView(provider: .init())
    }
}
