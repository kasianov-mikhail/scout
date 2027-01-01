//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

@MainActor
final class EventContextProvider: ObservableObject, RecordProvider {
    @Published var result: ProviderResult<EventContext>?
    @Published private(set) var partial: EventContext?

    private let sessionID: UUID
    private let deviceID: UUID?
    private let eventCount: Int?

    init(_ result: ProviderResult<EventContext>? = nil, sessionID: UUID, deviceID: UUID?, eventCount: Int? = nil) {
        self.sessionID = sessionID
        self.deviceID = deviceID
        self.result = result
        self.eventCount = eventCount
    }

    var isLoading: Bool {
        result == nil && partial == nil
    }

    func fetch(in database: RecordReader) async throws -> EventContext {
        let sessionID = self.sessionID
        let deviceID = self.deviceID

        async let model = database.deviceModel(for: deviceID)
        let record = try await database.lookup(recordName: sessionID.uuidString, fields: sessionFields)

        let info = SessionInfo(
            model: await model,
            osVersion: record["os_version"],
            appVersion: record["app_version"],
            buildNumber: record["build_number"],
            startDate: record["start_date"],
            endDate: record["end_date"]
        )

        try Task.checkCancellation()
        if info.endDate != nil, let count = record["event_count"] ?? eventCount {
            return EventContext(info: info, eventCount: count)
        }

        let context = EventContext(info: info, eventCount: nil)
        guard database.allowsSessionEventScan else {
            return context
        }

        partial = context
        return EventContext(info: info, eventCount: try await database.sessionEventCount(sessionID))
    }
}

private let sessionFields = [
    "app_version",
    "build_number",
    "os_version",
    "start_date",
    "end_date",
    "event_count",
]
