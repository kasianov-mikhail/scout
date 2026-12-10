//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct SessionsView: View {
    @ObservedObject var sessions: StatProvider
    @ObservedObject var activity: ActivityProvider

    @Environment(\.database) private var database

    var body: some View {
        let loading = sessions.isLoading || activity.isLoading

        Group {
            if let error = sessions.error ?? activity.error {
                ErrorView(error: error) {
                    await [sessions, activity].fetchIfFailed(in: database)
                }
            } else {
                let points = (try? sessions.result?.get()) ?? []
                let users = (try? activity.result?.get()) ?? []
                let stats = SessionStatistics(points: points, activity: users, now: Date())
                SessionOverviewContent(stats: stats, loading: loading)
            }
        }
        .loadingInk(isLoading: loading)
        .animation(.easeOut(duration: 0.2), value: loading)
        .task {
            await [sessions, activity].fetchIfNeeded(in: database)
        }
        .navigationTitle(en: "Sessions")
        .inlineNavigationTitle(divider: nil)
    }
}
