//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import Foundation
import Scout

@MainActor
final class IncidentContextProvider: ObservableObject, RecordProvider {
    @Published var result: ProviderResult<IncidentContext>?
    @Published private(set) var partial: IncidentContext?

    private let sessionID: UUID?
    private let deviceID: UUID?
    private let eventCount: Int?

    convenience init(_ context: some SessionContext, eventCount: Int?) {
        self.init(sessionID: context.sessionID, deviceID: context.deviceID, eventCount: eventCount)
    }

    init(_ result: ProviderResult<IncidentContext>? = nil, sessionID: UUID?, deviceID: UUID?, eventCount: Int? = nil) {
        self.result = result
        self.sessionID = sessionID
        self.deviceID = deviceID
        self.eventCount = eventCount
    }

    func fetch(in database: RecordReader) async throws -> IncidentContext {
        async let sessionTask = lookup(sessionID, fields: Self.sessionFields, in: database)
        async let deviceTask = lookup(deviceID, fields: Self.deviceFields, in: database)
        let (session, device) = try await (sessionTask, deviceTask)
        try Task.checkCancellation()

        var context = IncidentContext()
        context.model = device?["model"]
        context.osVersion = session?["os_version"]
        context.appVersion = session?["app_version"]
        context.sessionStart = session?["start_date"]
        context.sessionEnd = session?["end_date"]

        guard let sessionID, let session else {
            return context
        }
        if context.sessionEnd != nil, let count = session["event_count"] ?? eventCount {
            context.eventCount = count
            return context
        }

        guard database.allowsSessionEventScan else {
            return context
        }

        partial = context
        do {
            context.eventCount = try await database.sessionEventCount(sessionID)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            print("Failed to count session events: \(error)")
        }
        return context
    }

    private func lookup(_ id: UUID?, fields: [String], in database: RecordReader) async throws -> Record? {
        guard let id else {
            return nil
        }
        do {
            return try await database.lookup(recordName: id.uuidString, fields: fields)
        } catch is RecordNotFoundError {
            return nil
        }
    }

    private static let sessionFields = ["app_version", "os_version", "start_date", "end_date", "event_count"]
    private static let deviceFields = ["model"]
}
