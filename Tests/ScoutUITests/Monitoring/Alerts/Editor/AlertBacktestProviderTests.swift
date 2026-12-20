//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Testing

@testable import ScoutUI

@MainActor
struct AlertBacktestProviderTests {
    @Test("Only the latest valid draft loads history")
    func changingMetric() async {
        let database = DatabaseStub()
        let provider = AlertBacktestProvider(metric: .crashFreeSessions)
        let first = Task {
            await provider.refresh(for: AlertDraft(watch: .eventCount, eventName: "Search"), in: database)
        }
        first.cancel()
        await first.value

        await provider.refresh(for: AlertDraft(watch: .eventCount, eventName: "Open"), in: database)

        #expect(provider.metric == .eventCount(name: "Open"))
        #expect(provider.week != nil)
        #expect(database.seriesReadCount == 1)

        await provider.refresh(for: AlertDraft(watch: .eventCount), in: database)

        #expect(provider.result == nil)
        #expect(database.seriesReadCount == 1)
    }
}
