//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import ScoutDB
import ScoutDBTesting
import Testing

@testable import NativeConnector
@testable import ScoutUI

struct DevicePeriodCacheTests {
    static let thursday = Date(timeIntervalSince1970: 1_798_800_000).startOfWeek.addingDay(4)
    static let sunday = thursday.addingDay(-11).addingTimeInterval(3600)
    let cloud = InMemoryDatabase()
    let base: NativeDatabase

    init() async throws {
        let registry = SchemaRegistry(database: cloud)
        let store = EntityStore(database: cloud, registry: registry)
        try await CatalogEntry.publishAll(into: store, registry: registry)
        let storage = NativeDatabase.Storage(store: store, registry: registry)
        base = NativeDatabase { storage }
    }

    @Test("Switching device periods costs the same as repeating each warm read", arguments: [sunday, thursday])
    func switchingPeriods(now: Date) async throws {
        try await seedDevices(now: now)

        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let storage = RecordCacheStorage(directory: directory)

        for date in [now, now.addingWeek(1)] {
            func requests(for period: IncidentRange) async throws -> Int {
                let cache = RecordCache(storage: storage)
                let database = CachingDatabase(base: base, scope: "test", cache: cache, now: { date }, types: [])
                let range = period.range(now: date)
                let expected = try await base.devices(in: range)
                cloud.resetRequests()

                let activities = try await database.devices(in: range)
                let summaries = [DeviceModelSummary](activities: activities)
                let requests = cloud.requests

                #expect(requests[.query] == 0)
                #expect(requests[.continuation] == 0)
                #expect(activities == expected)
                #expect(summaries.first?.devices == 401)
                return requests.total
            }

            let coldMonth = try await requests(for: .month)
            let warmMonth = try await requests(for: .month)
            let coldYear = try await requests(for: .year)
            let switchedMonth = try await requests(for: .month)
            let switchedYear = try await requests(for: .year)
            let warmYear = try await requests(for: .year)

            #expect(warmMonth < coldMonth)
            #expect(warmYear < coldYear)
            #expect(switchedMonth == warmMonth)
            #expect(switchedYear == warmYear)

            if date == now {
                #expect(warmMonth <= 18)
                #expect(warmYear <= (now == Self.sunday ? 15 : 18))
            }
        }
    }

    @Test("Daily validation picks up late sessions and crashes in both periods, including crashes across the Monday boundary", arguments: [sunday, thursday])
    func lateWrites(now: Date) async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let cache = RecordCache(storage: RecordCacheStorage(directory: directory))
        var checkDate = now
        let monday = now.startOfDay.addingDay(now == Self.sunday ? -13 : -10)
        let device = UUID().uuidString
        let other = UUID().uuidString

        func write(_ type: String, _ id: String, _ date: Date, version: String = "1.0") async throws {
            var record = Record(recordType: type, recordID: UUID().uuidString)
            record["device_id"] = id
            record[type == SessionEntry.recordType ? "start_date" : "date"] = date
            record["app_version"] = version
            record["session_id"] = type == SessionEntry.recordType ? record.recordID : UUID().uuidString
            try await base.write(record: record)
        }

        func check() async throws {
            let date = checkDate
            checkDate = date.addingDay()
            let database = CachingDatabase(base: base, scope: "test", cache: cache, now: { date }, types: [])

            for period in [IncidentRange.year, .month] {
                let range = period.range(now: now)
                let expected = try await base.devices(in: range)

                for _ in 0..<2 {
                    cloud.resetRequests()
                    #expect(try await database.devices(in: range) == expected)
                    #expect(cloud.requests[.query] == 0)
                    #expect(cloud.requests[.continuation] == 0)
                }
            }
        }

        try await check()
        try await write(SessionEntry.recordType, other, monday)
        try await write(SessionEntry.recordType, device, monday.addingTimeInterval(-1))
        try await check()
        try await write(SessionEntry.recordType, device, monday.addingDay(-2))
        try await check()

        try await write(SessionEntry.recordType, device, monday.addingDay(-2), version: "2.0")
        try await check()
        try await write(SessionEntry.recordType, device, monday.addingDay(-9))
        try await check()

        try await write(CrashEntry.recordType, device, monday.addingTimeInterval(-1))
        try await check()
        try await write(CrashEntry.recordType, other, monday.addingTimeInterval(-1))
        try await write(CrashEntry.recordType, device, monday)
        try await write(CrashEntry.recordType, UUID().uuidString, monday)
        try await check()
    }

    @Test("Frozen history skips remote reads for one day and retries a failed validation")
    func dailyCheck() async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let cache = RecordCache(storage: RecordCacheStorage(directory: directory))
        let database = CachingDatabase(base: base, scope: "test", cache: cache, now: { Self.thursday }, types: [])
        let start = Self.thursday.startOfWeek.addingWeek(-3)
        let range = start..<start.addingWeek()
        #expect(try await database.devices(in: range).isEmpty)

        var session = Record(recordType: SessionEntry.recordType, recordID: UUID().uuidString)
        session["device_id"] = UUID().uuidString
        session["session_id"] = session.recordID
        session["start_date"] = start
        try await base.write(record: session)
        let expected = try await base.devices(in: range)

        cloud.resetRequests()
        let warm = CachingDatabase(base: base, scope: "test", cache: cache, now: { Self.thursday.addingDay().addingTimeInterval(-1) }, types: [])
        #expect(try await warm.devices(in: range).isEmpty)
        #expect(cloud.requests.total == 0)

        let expired = CachingDatabase(base: base, scope: "test", cache: cache, now: { Self.thursday.addingDay() }, types: [])
        cloud.errors = [URLError(.timedOut)]
        #expect(try await expired.devices(in: range) == expected)
        #expect(cloud.requests.failures == 1)
        #expect(try await expired.devices(in: range) == expected)

        let next = CachingDatabase(base: base, scope: "test", cache: cache, now: { Self.thursday.addingDay(2) }, types: [])
        cloud.resetRequests()
        #expect(try await next.devices(in: range) == expected)
        #expect(cloud.requests.total > 0)

        cloud.resetRequests()
        #expect(try await next.devices(in: range) == expected)
        #expect(cloud.requests.total == 0)
    }

    private func seedDevices(now: Date) async throws {
        var records: [Record] = []

        for _ in 0..<401 {
            let id = UUID().uuidString
            var device = Record(recordType: DeviceEntry.recordType, recordID: id)
            device["device_id"] = id
            device["model"] = "iPhone15,3"
            device["date"] = now.addingDay(-23)
            records.append(device)

            for age in [23, 17, 2] {
                var session = Record(recordType: SessionEntry.recordType, recordID: UUID().uuidString)
                session["device_id"] = id
                session["start_date"] = now.addingDay(-age)
                session["session_id"] = session.recordID
                session["app_version"] = "1.0"
                session["os_version"] = "iOS 18.0"
                records.append(session)
            }
        }
        try await base.write(records: records)
    }
}
