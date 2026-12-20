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
@Suite("SessionEntry+Recovery")
struct SessionEntryRecoveryTests {
    let context = NSManagedObjectContext.inMemoryContext()
    let identity = Identity.stub
    let date = TestDate.reference

    @Test("Recovery queues the persisted count after a restart without local event rows")
    func countAfterRestart() throws {
        let store = try TemporaryStore()
        defer { store.tearDown() }
        let writer = try store.container().newBackgroundContext()
        let snapshot = identity.snapshot

        try writer.performAndWait {
            let session = try #require(try writer.makeLinkedSession(identity: snapshot))
            session.seedDelivery(pending: false, for: "cloud", in: writer)
            session.registerEvent()
            session.registerEvent()
            try writer.save()
        }
        store.tearDown()

        let reader = try store.container().newBackgroundContext()
        try reader.performAndWait {
            let recovery = SessionEntry.Recovery(openLaunchIDs: [UUID()])
            try recovery.execute(in: reader)
            let session = try #require(try reader.fetchAll(SessionEntry.self).first)
            #expect(session.endDate != nil)
            #expect(session.record["event_count"] == 2)

            let delivery = try #require(session.delivery(for: "cloud"))
            #expect(delivery.isPending)
            delivery.isPending = false
            try reader.save()
            try recovery.execute(in: reader)
            #expect(!delivery.isPending)
        }
    }

    private func staleLaunch() -> LaunchEntry {
        let launch = LaunchEntry.stub(date: date, in: context)
        launch.launchID = UUID()
        return launch
    }

    @Test("Closes sessions from previous launches")
    func closesStale() throws {
        let session = SessionEntry.stub(date: date, launch: staleLaunch(), in: context)

        try context.save()
        try SessionEntry.Recovery(openLaunchIDs: [identity.launch]).execute(in: context)

        #expect(session.endDate == date)
    }

    @Test("Does not close sessions from current launch")
    func skipsCurrent() throws {
        let launch = LaunchEntry.stub(date: date, in: context)
        let session = SessionEntry.stub(date: date, launch: launch, in: context)

        try context.save()
        try SessionEntry.Recovery(openLaunchIDs: [identity.launch]).execute(in: context)

        #expect(session.endDate == nil)
    }

    @Test("Closes a session without a launch")
    func closesUnlinked() throws {
        let session = SessionEntry.stub(date: date, in: context)

        try context.save()
        try SessionEntry.Recovery(openLaunchIDs: [identity.launch]).execute(in: context)

        #expect(session.endDate == date)
    }

    @Test("Does not modify already completed sessions")
    func skipsCompleted() throws {
        let endDate = date.addingTimeInterval(60)
        let session = SessionEntry.stub(date: date, endDate: endDate, launch: staleLaunch(), in: context)

        try context.save()
        try SessionEntry.Recovery(openLaunchIDs: [identity.launch]).execute(in: context)

        #expect(session.endDate == endDate)
    }

    @Test("Uses latest child event date as endDate")
    func endDateFromChildEvent() throws {
        let session = SessionEntry.stub(date: date, launch: staleLaunch(), in: context)

        let latest = date.addingTimeInterval(120)
        EventEntry.stub(name: "x", date: latest, session: session, in: context)

        try context.save()
        try SessionEntry.Recovery(openLaunchIDs: [identity.launch]).execute(in: context)

        #expect(session.endDate == latest)
    }
}
