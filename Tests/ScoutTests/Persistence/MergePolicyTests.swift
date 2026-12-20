//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import CoreData
import Testing

@testable import Scout
@testable import Support

@MainActor
@Suite("Merge policy")
struct MergePolicyTests {
    @Test("An event saved after another context delivered the closing count queues a correction", arguments: [false, true])
    func closeDuringLog(existing: Bool) throws {
        let store = try TemporaryStore()
        defer { store.tearDown() }
        let container = try store.container()
        let identity = Identity.stub.snapshot
        let closer = container.newBackgroundContext()
        let logger = container.newBackgroundContext()

        if existing {
            try closer.performAndWait {
                _ = try closer.makeLinkedSession(identity: identity)
                try closer.save()
            }
        }

        try logger.performAndWait {
            logger.mergePolicy = NSMergePolicy.scout
            let session = try #require(try logger.makeLinkedSession(identity: identity))
            session.registerEvent()
        }

        try closer.performAndWait {
            let session = try #require(try closer.makeLinkedSession(identity: identity))
            session.seedDelivery(pending: false, for: "cloud", in: closer)
            try closer.save()

            try SessionEntry.Complete(launchID: identity.launch).execute(in: closer)
            #expect(session.record["event_count"] == 0)
            session.delivery(for: "cloud")?.isPending = false
            try closer.save()
        }

        try logger.performAndWait { try logger.save() }

        let reader = container.newBackgroundContext()
        try reader.performAndWait {
            let session = try #require(try reader.fetchAll(SessionEntry.self).first)
            #expect(session.record["event_count"] == 1)
            #expect(session.delivery(for: "cloud")?.isPending == true)
        }
    }

    @Test("Overlapping batches add their own events even when both create the session", arguments: [false, true])
    func concurrentEventCounts(existing: Bool) throws {
        let store = try TemporaryStore()
        defer { store.tearDown() }
        let container = try store.container()
        let identity = Identity.stub.snapshot

        if existing {
            let seed = container.newBackgroundContext()
            try seed.performAndWait {
                let session = try #require(try seed.makeLinkedSession(identity: identity))
                session.registerEvent()
                try seed.save()
            }
        }

        let writers = [container.newBackgroundContext(), container.newBackgroundContext()]
        for (index, writer) in writers.enumerated() {
            try writer.performAndWait {
                writer.mergePolicy = NSMergePolicy.scout
                let session = try #require(try writer.makeLinkedSession(identity: identity))
                for _ in 0...index {
                    session.registerEvent()
                }
            }
        }

        for writer in writers {
            try writer.performAndWait { try writer.save() }
        }

        let reader = container.newBackgroundContext()
        try reader.performAndWait {
            let sessions = try reader.fetchAll(SessionEntry.self)
            #expect(sessions.count == 1)
            #expect(sessions.first?.eventCount?.intValue == (existing ? 4 : 3))
        }
    }

    /// Uniqueness constraints are only enforced by the SQLite store, so this
    /// builds a real file-backed store (an in-memory store would silently allow
    /// the duplicate) to prove the merge policy dedupes a colliding insert
    /// instead of throwing.
    ///
    @Test("A duplicate insert on the same natural key dedupes instead of throwing")
    func duplicateInsertDedupes() throws {
        let store = try TemporaryStore()
        defer { store.tearDown() }
        let container = try store.container()

        // The main-queue viewContext is off-limits here: Swift Testing runs on a
        // background thread, and mutating it there races the main run loop's own
        // change processing — an intermittent CI crash in
        // -[NSManagedObjectContext _processPendingUpdates:]. A private-queue
        // context confines every mutation to performAndWait instead.
        let context = container.newBackgroundContext()
        context.mergePolicy = NSMergePolicy.scout

        let eventID = UUID()
        let events = try context.performAndWait {
            let first = EventEntry.stub(name: "first", in: context)
            first.eventID = eventID
            try context.save()

            let second = EventEntry.stub(name: "second", in: context)
            second.eventID = eventID
            try context.save()

            let request = NSFetchRequest<EventEntry>(entityName: "EventEntry")
            return try context.fetch(request)
        }
        #expect(events.count == 1)
    }

    /// Attaching a metrics row to a session enlists that session in the save's
    /// optimistic locking, so writes racing an update of the same session fail
    /// with "Could not merge changes" on the default policy — the burst of
    /// "Failed to save metrics" the telemetry handler used to print.
    ///
    @Test("Concurrent writes touching one session merge instead of failing")
    func concurrentSessionWritesMerge() async throws {
        let store = try TemporaryStore()
        defer { store.tearDown() }
        let container = try store.container()

        let identity = Identity.stub.snapshot
        try await container.performBackgroundTask { @Sendable context in
            _ = try context.makeLinkedSession(identity: identity)
            try context.save()
        }

        let failures = Protected<[String]>([])

        await withTaskGroup(of: Void.self) { group in
            for value in 1...20 {
                group.addTask {
                    do {
                        try await container.performBackgroundTask { context in
                            context.mergePolicy = NSMergePolicy.scout
                            try saveMetrics(
                                "counter",
                                date: Date(),
                                category: Telemetry.Export.counter.rawValue,
                                value: value,
                                identity: identity,
                                context
                            )
                            try context.save()
                        }
                    } catch {
                        failures.mutate { $0.append(error.localizedDescription) }
                    }
                }
            }
            for _ in 1...10 {
                group.addTask {
                    do {
                        try await container.performBackgroundTask { context in
                            context.mergePolicy = NSMergePolicy.scout

                            let session = try context.existing(
                                SessionEntry.self, key: "sessionID", id: identity.session)
                            session?.endDate = Date()
                            try context.save()
                        }
                    } catch {
                        failures.mutate { $0.append(error.localizedDescription) }
                    }
                }
            }
        }

        #expect(failures.current.isEmpty)

        let context = container.newBackgroundContext()
        try context.performAndWait {
            let request = NSFetchRequest<SessionEntry>(entityName: "SessionEntry")
            let sessions = try context.fetch(request)
            #expect(sessions.first?.scopedEntries.count == 20)
        }
    }

    /// The fetch-then-insert in `linkedSession` races across background
    /// contexts (telemetry, logs, incidents all write concurrently), so this
    /// hammers it from many tasks and expects the uniqueness constraints to
    /// collapse the colliding inserts to a single row per lifecycle entity.
    ///
    @Test("Racing linkedSession writes collapse to one row per lifecycle entity")
    func concurrentLinkedSessionDedupes() async throws {
        let store = try TemporaryStore()
        defer { store.tearDown() }
        let container = try store.container()

        let identity = Identity.stub.snapshot
        let failures = Protected<[String]>([])

        await withTaskGroup(of: Void.self) { group in
            for _ in 1...20 {
                group.addTask {
                    do {
                        try await container.performBackgroundTask { context in
                            context.mergePolicy = NSMergePolicy.scout
                            let session = try context.makeLinkedSession(identity: identity)
                            session?.registerEvent()
                            try context.save()
                        }
                    } catch {
                        failures.mutate { $0.append(error.localizedDescription) }
                    }
                }
            }
        }

        #expect(failures.current.isEmpty)

        let context = container.newBackgroundContext()
        try context.performAndWait {
            for entity in ["DeviceEntry", "InstallEntry", "LaunchEntry", "SessionEntry"] {
                let request = NSFetchRequest<NSManagedObject>(entityName: entity)
                let count = try context.count(for: request)
                #expect(count == 1, "\(entity) deduplicated")
            }
            #expect(try context.fetchAll(SessionEntry.self).first?.eventCount == 20)
        }
    }

    /// The worst interleaving behind the empty-overwrites-filled bug.
    ///
    /// A bare `linkedSession` row and a filled session for the same ID are
    /// both in flight before either saves. The constraint merge must keep the
    /// filled attributes instead of blanking them with the bare insert's nils.
    ///
    @Test("A bare duplicate insert keeps the filled session fields")
    func bareDuplicateKeepsFilledFields() throws {
        let store = try TemporaryStore()
        defer { store.tearDown() }
        let container = try store.container()

        let identity = Identity.stub.snapshot

        let filler = container.newBackgroundContext()
        filler.mergePolicy = NSMergePolicy.scout
        let racer = container.newBackgroundContext()
        racer.mergePolicy = NSMergePolicy.scout

        try filler.performAndWait {
            let session = try #require(try filler.makeLinkedSession(identity: identity))
            session.appVersion = "1.2.3"
            session.osVersion = "26.0"
        }
        try racer.performAndWait {
            _ = try racer.makeLinkedSession(identity: identity)
        }
        try filler.performAndWait {
            try filler.save()
        }
        try racer.performAndWait {
            try racer.save()
        }

        let context = container.newBackgroundContext()
        try context.performAndWait {
            let request = NSFetchRequest<SessionEntry>(entityName: "SessionEntry")
            let sessions = try context.fetch(request)
            #expect(sessions.count == 1)
            #expect(sessions.first?.appVersion == "1.2.3")
            #expect(sessions.first?.osVersion == "26.0")
        }
    }
}
