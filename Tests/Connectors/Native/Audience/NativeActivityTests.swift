//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import ConnectorSupport
import CoreData
import Foundation
import ScoutDB
import ScoutDBTesting
import Testing

@testable import NativeConnector
@testable import Scout
@testable import Support

@Suite("Native activity from visit gaps")
struct NativeActivityTests {
    @Test("The Home window retains rolling counts with fewer vector reads")
    func homeWindow() async throws {
        var visits = (0..<402).map { Visit(device: $0 % 7, offset: $0, gap: $0 < 7 ? 30 : 7) }
        // This device contributes to the first MAU only, 29 days after its visit.
        visits.append(Visit(device: 8, offset: 336, gap: 30))
        let records = visits.map(\.gapRecord)

        let cloud = ScoutDBTesting.InMemoryDatabase()
        let database = try await makeDatabase(cloud: cloud, records: records)
        let recent = day(365)..<day(402)
        let expected = ActivityPoint.points(visits: visits.map(\.datedID), in: recent)

        cloud.resetRequests()
        let full = try await database.activity(in: day(30)..<day(402))
        let original = cloud.requests
        #expect(full.suffix(37).map(\.values) == expected.map(\.values))

        cloud.resetRequests()
        let points = try await database.activity(in: recent)
        #expect(points.map(\.values) == expected.map(\.values))
        #expect(points.first?.mau == 8)
        #expect(points.last?.mau == 7)
        #expect(cloud.requests.records < original.records)
        #expect(cloud.requests[.query] == 0)
        #expect(cloud.requests[.continuation] == 0)
    }

    @Test("Activity of devices that stamp gaps comes from the gap series alone")
    func stampedActivity() async throws {
        let visits = makeVisits()
        let database = try await makeDatabase(cloud: ScoutDBTesting.InMemoryDatabase(), records: visits.flatMap { [$0.session(version: "2.0"), $0.gapRecord] })

        for range in [day(30)..<day(90), day(40)..<day(75, hour: 6)] {
            let expected = ActivityPoint.points(visits: visits.filter { $0.date < range.upperBound }.map(\.datedID), in: range)

            #expect(!expected.isEmpty)
            #expect(try await database.activity(in: range).map(\.values) == expected.map(\.values))
        }
    }

    @Test("Only visits with gaps contribute during an SDK upgrade")
    func mixedActivity() async throws {
        let visits = makeVisits()
        let stamped = visits.filter { $0.offset >= $0.upgradeDay }
        let records = visits.flatMap { [$0.visitRecord, $0.session(version: $0.offset < $0.upgradeDay ? "1.0" : "2.0")] }
        let gaps = stamped.map { $0.upgradedGapRecord(visits: visits) }
        let cloud = ScoutDBTesting.InMemoryDatabase()
        let database = try await makeDatabase(cloud: cloud, records: records + gaps)

        let range = day(0)..<day(90)
        let expected = ActivityPoint.points(visits: stamped.map(\.datedID), in: range)
        cloud.resetRequests()
        let points = try await database.activity(in: range)

        #expect(points.map(\.values) == expected.map(\.values))
        #expect(cloud.requests.total == 3)
    }

    @MainActor
    @Test("Visit and gap survive either delivery order and replay", arguments: [false, true])
    func visitGapDelivery(gapFirst: Bool) async throws {
        let context = NSManagedObjectContext.inMemoryContext()
        let date = day(1)
        let device = DeviceEntry.stub(date: date, in: context)
        let install = InstallEntry.stub(date: date, device: device, in: context)
        let launch = LaunchEntry.stub(date: date, install: install, in: context)
        try VisitEntry.Trigger(launchID: launch.launchID, date: date).execute(in: context)

        let visit = try #require(context.fetchAll(VisitEntry.self).first)
        let gap = try #require(context.fetchAll(VisitGapEntry.self).first)
        let first = gapFirst ? gap.record : visit.record
        let second = gapFirst ? visit.record : gap.record
        let database = try await makeDatabase(cloud: ScoutDBTesting.InMemoryDatabase(), records: [first])
        try await database.write(records: [second])
        try await database.write(records: [visit.record, gap.record])

        let store = try await database.resolve()
        for record in [first, second] {
            let saved = try await store.fetch(entity: record.recordType, uuids: [record.recordID])
            #expect(saved.map(\.uuid) == [record.recordID])
        }
        let points = try await database.activity(in: date..<day(2))
        #expect(points.map(\.dau) == [1])
    }

    @Test("A legacy gap and a later prefixed gap contribute to the same activity series")
    func legacyGap() async throws {
        let old = Visit(device: 0, offset: 0, gap: 30)
        let legacy = Record(recordType: VisitGapEntry.recordType, recordID: old.visitRecord.recordID, fields: old.gapRecord.fields)
        let database = try await makeDatabase(cloud: ScoutDBTesting.InMemoryDatabase(), records: [legacy])
        let next = Visit(device: 0, offset: 1, gap: 1)
        try await database.write(records: [next.visitRecord, next.gapRecord])

        let points = try await database.activity(in: day(0)..<day(2))
        #expect(points.map(\.dau) == [1, 1])
        #expect(points.map(\.mau) == [1, 1])
    }

    @Test("Visits and sessions cannot fill an empty gap series")
    func missingGaps() async throws {
        let visit = Visit(device: 0, offset: 0, gap: 30)
        let cloud = ScoutDBTesting.InMemoryDatabase()
        let database = try await makeDatabase(cloud: cloud, records: [visit.visitRecord, visit.session(version: "1.0")])

        cloud.resetRequests()
        #expect(try await database.activity(in: day(0)..<day(1)).isEmpty)
        #expect(cloud.requests.total == 3)
    }
}

private struct Visit {
    let device: Int
    let offset: Int
    let gap: Int

    var upgradeDay: Int {
        10 + device * 3
    }

    var date: Date {
        day(offset, hour: (device * 5 + offset) % 24)
    }

    var datedID: DatedID {
        DatedID(date: date, id: "device-\(device)")
    }

    var visitRecord: Record {
        var record = Record(recordType: VisitEntry.recordType, recordID: "device-\(device)-\(offset)")
        record["date"] = date
        record["device_id"] = "device-\(device)"
        return record
    }

    var gapRecord: Record {
        gapRecord(gap: gap)
    }

    func upgradedGapRecord(visits: [Visit]) -> Record {
        let isFirstStamped = !visits.contains { $0.device == device && $0.offset >= upgradeDay && $0.offset < offset }
        return gapRecord(gap: isFirstStamped ? VisitGapEntry.cap : gap)
    }

    func session(version: String) -> Record {
        var record = Record(recordType: SessionEntry.recordType, recordID: "session-\(device)-\(offset)")
        record["start_date"] = date
        record["session_id"] = "session-\(device)-\(offset)"
        record["app_version"] = version
        record["device_id"] = "device-\(device)"
        return record
    }

    private func gapRecord(gap: Int) -> Record {
        var record = Record(recordType: VisitGapEntry.recordType, recordID: "gap-device-\(device)-\(offset)")
        record["date"] = date
        record["gap"] = String(gap)
        record["app_version"] = "2.0"
        record["device_id"] = "device-\(device)"
        return record
    }
}

private func makeVisits() -> [Visit] {
    (0..<10).flatMap { device in
        var visits: [Visit] = []
        var previous: Int?

        for current in 0..<90 where isVisit(device: device, day: current) {
            let gap = previous.map { min(current - $0, VisitGapEntry.cap) } ?? VisitGapEntry.cap
            visits.append(Visit(device: device, offset: current, gap: gap))
            previous = current
        }
        return visits
    }
}

private func isVisit(device: Int, day: Int) -> Bool {
    switch device % 4 {
    case 3:
        (day * 5 + device).isMultiple(of: 37)
    case 2:
        (day * 3 + device).isMultiple(of: 11)
    default:
        (day * 37 + device * 11) % 7 < 2 + device % 3
    }
}

private func makeDatabase(cloud: ScoutDBTesting.InMemoryDatabase, records: [Record]) async throws -> NativeDatabase {
    let registry = SchemaRegistry(database: cloud)
    let store = EntityStore(database: cloud, registry: registry)

    try await CatalogEntry.publishAll(into: store, registry: registry)

    let database = NativeDatabase { .init(store: store, registry: registry) }
    try await database.write(records: records)
    return database
}

extension ActivityPoint {
    fileprivate var values: [Int64] {
        [date, Int64(dau), Int64(wau), Int64(mau)]
    }
}

private func day(_ index: Int, hour: Int = 0) -> Date {
    TestDate.reference.addingTimeInterval(TimeInterval(index) * .day + TimeInterval(hour) * .hour)
}
