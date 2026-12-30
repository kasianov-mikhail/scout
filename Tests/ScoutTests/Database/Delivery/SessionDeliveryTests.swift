//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

@preconcurrency import CoreData
import Logging
import Testing

@testable import Scout
@testable import Support

extension DeliverTests {
    enum SessionUpdate: CaseIterable {
        case close
        case lateEvent
        case lateEventSavedAfterAcknowledgement
    }

    @Test("An overlapping acknowledgement preserves the latest session", arguments: SessionUpdate.allCases)
    func sessionUpdateDuringAcknowledgement(update: SessionUpdate) async throws {
        let store = try TemporaryStore()
        defer { store.tearDown() }
        let container = try store.container()
        let identity = Identity.stub.snapshot
        let seed = container.viewContext
        _ = try #require(try seed.makeLinkedSession(identity: identity))
        try seed.save()

        let close = SessionEntry.Complete(launchID: identity.launch)
        if update != .close {
            try close.execute(in: seed)
        }
        let backend = cloudBackend
        try SyncableEntry.plan(backends: [backend], in: seed)

        let sender = seed.backgroundSibling()
        sender.automaticallyMergesChangesFromParent = true
        let writer = seed.backgroundSibling()

        // Save on a sibling after the sender checked its snapshot, before SQLite commits the acknowledgement.
        let token = NotificationCenter.default.addObserver(
            forName: .NSManagedObjectContextWillSave,
            object: sender,
            queue: nil
        ) { _ in
            do {
                try writer.performAndWait {
                    if update == .close {
                        try close.execute(in: writer)
                        return
                    }

                    let event = LogEvent(
                        level: .info,
                        message: "late",
                        metadata: nil,
                        source: nil,
                        file: #file,
                        function: #function,
                        line: #line
                    )

                    try event.log(date: Date(), identity: identity, context: writer)
                    if update == .lateEvent {
                        try writer.save()
                    }
                }
            } catch {
                Issue.record(error)
            }
        }
        defer { NotificationCenter.default.removeObserver(token) }

        let sessions = RecordSender<SessionEntry>(backend: backend)
        try await sessions.deliver(in: sender)
        let first = try #require(cloud.records.first)
        #expect((first["end_date"] as Date? != nil) == (update != .close))
        #expect((first["event_count"] as Int?) == (update == .close ? nil : 0))

        if update == .lateEventSavedAfterAcknowledgement {
            try writer.performAndWait { try writer.save() }
        }

        let reader = seed.backgroundSibling()
        try reader.performAndWait {
            let session = try #require(try reader.fetchAll(SessionEntry.self).first)
            #expect(session.endDate != nil)
            #expect(session.delivery(for: backend.id)?.isPending == true)
            try SyncableEntry.plan(backends: [backend], in: reader)
        }

        try await sessions.deliver(in: reader)
        try await sessions.deliver(in: reader)
        #expect(cloud.records.count == 2)
        #expect(cloud.records.last?["end_date"] as Date? != nil)
        #expect(cloud.records.last?["event_count"] == (update == .close ? 0 : 1))

        try await RecordSender<EventEntry>(backend: backend).deliver(in: reader)
        #expect(cloud.records.count(of: "Event") == (update == .close ? 0 : 1))
    }
}
