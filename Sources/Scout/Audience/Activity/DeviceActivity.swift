//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

package protocol DeviceSliceReader: Sendable {
    func deviceSlice(in range: Range<Date>) async throws -> [DeviceActivity]
    func deviceHistory(in range: Range<Date>, prefetching recordNames: [String]) async throws -> DeviceHistory
}

package struct DeviceHistory: Sendable {
    package let series: [MetricSeries]
    package var recordNames: [String] = []

    package init(range: Range<Date>, read: @Sendable (LifecycleSeriesQuery) async throws -> [MetricSeries]) async throws {
        async let sessions = read(.init(name: Session.recordType, bucket: .hour, byVersion: true, range: range))
        async let crashes = read(.init(name: Crash.recordType, bucket: .hour, byVersion: true, range: range))
        series = try await sessions + crashes
    }
}

package struct DeviceActivity: Equatable, Sendable {
    package let deviceID: String
    package let model: String?
    package let osVersion: String?
    package let lastSeen: Date
    package let sessions: Int
    package let crashes: Int

    package init(deviceID: String, model: String?, osVersion: String?, lastSeen: Date, sessions: Int, crashes: Int) {
        self.deviceID = deviceID
        self.model = model
        self.osVersion = osVersion
        self.lastSeen = lastSeen
        self.sessions = sessions
        self.crashes = crashes
    }
}
