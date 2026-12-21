//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import Testing

@testable import ScoutUI
@testable import Support

@MainActor
@Suite("DevicesProvider")
struct DevicesProviderTests {
    @Test("Each device counts on the last day it started a session in the last 30 days")
    func latestSession() async throws {
        let today = Date().startOfDay
        let device = UUID()
        let database = DatabaseStub()
        database.add(
            .sessionStub(sessionID: UUID(), launchID: UUID(), installID: UUID(), startDate: today.addingDay(-30), deviceID: UUID()),
            .sessionStub(sessionID: UUID(), launchID: UUID(), installID: UUID(), startDate: today.addingDay(-29), deviceID: UUID()),
            .sessionStub(sessionID: UUID(), launchID: UUID(), installID: UUID(), startDate: today.addingDay(-1), deviceID: device),
            .sessionStub(sessionID: UUID(), launchID: UUID(), installID: UUID(), startDate: today.addingTimeInterval(3600), deviceID: device),
            .sessionStub(sessionID: UUID(), launchID: UUID(), installID: UUID(), startDate: today, deviceID: UUID()),
            .sessionStub(sessionID: UUID(), launchID: UUID(), installID: UUID(), startDate: today.addingDay(), deviceID: UUID())
        )

        let counts = try await DevicesProvider().fetch(in: database)
        #expect(counts == [today.addingDay(-29): 1, today: 2])
    }

    @Test("No sessions yields no device counts")
    func empty() async throws {
        let counts = try await DevicesProvider().fetch(in: DatabaseStub())
        #expect(counts.isEmpty)
    }
}
