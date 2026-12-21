//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import ScoutDB
import ScoutDBTesting
import Testing

@testable import NativeConnector
@testable import Scout
@testable import Support

@Suite("NativeDatabase")
struct NativeDatabaseTests {
    let database: NativeDatabase

    init() {
        database = .inMemory()
    }

    @Test("Event records round-trip through the store")
    func eventRoundTrip() async throws {
        try await database.write(record: makeEventRecord(id: "e-1", name: "purchase"))

        let query = RecordQuery(
            recordType: Event.self,
            filters: [RecordQuery.Filter(field: "name", op: .equals, value: .string("purchase"))]
        )
        let chunk = try await database.read(matching: query, fields: Event.desiredKeys)
        let record = try #require(chunk.records.first)

        #expect(chunk.records.count == 1)
        #expect(record.recordID == "e-1")
        #expect(record["uuid"] == "e-1")
        #expect(record["name"] == "purchase")
        #expect(record["level"] == "info")
        #expect(record["param_count"] == Int64(2))
    }

    @Test("A read fetches only the asked fields and the sort field, and skips names the entity does not define")
    func selectedFields() async throws {
        try await database.write(record: makeEventRecord(id: "e-1", name: "purchase"))

        let chunk = try await database.read(matching: RecordQuery(recordType: Event.self), fields: ["name", "uuid", "ghost"])
        let record = try #require(chunk.records.first)

        #expect(Set(record.fields.keys) == ["name", "uuid", "date"])
        #expect(record["name"] == "purchase")
        #expect(record["uuid"] == "e-1")
    }

    @Test("A symbol file is stored as a CloudKit asset and reads back as bytes")
    func symbolFileAsset() async throws {
        var record = Record(recordType: BundledSymbols.fileType, recordID: "s-1")
        record["file"] = Data([1, 2, 3])
        record["image_uuid"] = "C8ED9CB2-606E-301A-A5F8-CAA01E39224F"

        try await database.write(record: record)

        let stored = try #require(try await database.resolve().fetch(uuid: "s-1"))
        #expect(stored.values["file"] == .asset(Data([1, 2, 3])))
        #expect(try await database.lookup(recordName: "s-1", fields: nil)["file"] == Data([1, 2, 3]))
    }

    @Test("Reads honor sort and paginate through a cursor")
    func pagination() async throws {
        for (index, hour) in [12, 10, 14].enumerated() {
            var record = makeEventRecord(id: "e-\(index)", name: "tap")
            record["date"] = TestDate.reference.addingTimeInterval(TimeInterval(hour) * .hour)
            try await database.write(record: record)
        }

        let query = RecordQuery(
            recordType: Event.self,
            sort: [RecordQuery.Sort(field: "date", ascending: false)]
        )
        let first = try await database.read(matching: query, fields: nil, limit: 2)
        #expect(first.records.map(\.recordID) == ["e-2", "e-0"])

        let cursor = try #require(first.cursor)
        let rest = try await cursor.next()
        #expect(rest.records.map(\.recordID) == ["e-1"])
        #expect(rest.cursor == nil)
    }

    @Test("A limited read walks the full ordered set across pages without gaps or dupes")
    func multiPageContinuation() async throws {
        for index in 0..<5 {
            try await database.write(record: makeSessionRecord(id: "s-\(index)", device: "a", day: index))
        }

        let query = RecordQuery(
            recordType: Session.self,
            sort: [RecordQuery.Sort(field: "start_date", ascending: false)]
        )

        var ids: [String] = []
        var chunk = try await database.read(matching: query, fields: Session.desiredKeys, limit: 2)
        #expect(chunk.records.count == 2)
        ids += chunk.records.map(\.recordID)
        while let cursor = chunk.cursor {
            chunk = try await cursor.next()
            #expect(chunk.records.count <= 2)
            ids += chunk.records.map(\.recordID)
        }

        #expect(ids == ["s-4", "s-3", "s-2", "s-1", "s-0"])
    }

    @Test("An unlimited read returns one page and a cursor instead of the whole history")
    func unlimitedReadPages() async throws {
        let records = (0...defaultRecordPageSize).map { index in
            var record = makeEventRecord(id: "e-\(index)", name: "tap")
            record["date"] = TestDate.reference.addingTimeInterval(TimeInterval(index))
            return record
        }
        try await database.write(records: records)

        let query = RecordQuery(
            recordType: Event.self,
            sort: [RecordQuery.Sort(field: "date", ascending: false)]
        )
        let first = try await database.read(matching: query, fields: Event.desiredKeys)
        #expect(first.records.count == defaultRecordPageSize)
        #expect(first.records.first?.recordID == "e-\(defaultRecordPageSize)")

        let cursor = try #require(first.cursor)
        let rest = try await cursor.next()
        #expect(rest.records.map(\.recordID) == ["e-0"])
        #expect(rest.cursor == nil)
    }

    @Test("A limited read without a sort pages newest first by the entity's date")
    func unsortedLimitedReadPages() async throws {
        for index in 0..<3 {
            try await database.write(record: makeSessionRecord(id: "s-\(index)", device: "a", day: index))
        }

        let first = try await database.read(matching: RecordQuery(recordType: Session.self), fields: nil, limit: 2)
        #expect(first.records.map(\.recordID) == ["s-2", "s-1"])

        let cursor = try #require(first.cursor)
        let rest = try await cursor.next()
        #expect(rest.records.map(\.recordID) == ["s-0"])
    }

    @Test("Lookup restores a record by its identifier")
    func lookup() async throws {
        try await database.write(record: makeEventRecord(id: "e-9", name: "open"))

        let record = try await database.lookup(recordName: "e-9", fields: ["params"])
        let params: Data? = record["params"]

        #expect(record.recordType == EventEntry.recordType)
        #expect(params == Data("{}".utf8))

        await #expect(throws: RecordNotFoundError.self) {
            _ = try await database.lookup(recordName: "ghost", fields: nil)
        }
    }

    @Test("A read by uuid membership fetches those records of the entity by identifier")
    func readByUUIDs() async throws {
        for id in ["e-1", "e-2", "e-3"] {
            try await database.write(record: makeEventRecord(id: id, name: "open"))
        }
        try await database.write(record: makeMetricRecord(id: "m-1", name: "checkout", value: 3))

        let query = RecordQuery(
            recordType: Event.self,
            filters: [RecordQuery.Filter(field: "uuid", op: .in, value: .strings(["e-3", "e-1", "m-1", "ghost"]))]
        )
        let chunk = try await database.read(matching: query, fields: Event.desiredKeys)

        #expect(chunk.records.map(\.recordID) == ["e-1", "e-3"])
        #expect(chunk.records.first?["name"] == "open")
        #expect(chunk.cursor == nil)
    }

    @Test("Metric series come back per name within a category")
    func metricSeries() async throws {
        try await database.write(record: makeMetricRecord(id: "m-1", name: "checkout", value: 3))
        try await database.write(record: makeMetricRecord(id: "m-2", name: "checkout", value: 4))
        try await database.write(record: makeMetricRecord(id: "m-3", name: "signup", value: 9))
        var foreign = makeMetricRecord(id: "m-4", name: "checkout", value: 100)
        foreign["category"] = "counter"
        try await database.write(record: foreign)

        let range = TestDate.reference..<TestDate.reference.addingTimeInterval(.day)
        let series = try await database.metricSeries(
            matching: MetricSeriesQuery(
                category: "timer",
                values: .int,
                bucket: .hour,
                range: range
            )
        )

        #expect(Set(series.map(\.name)) == ["checkout", "signup"])
        let checkout = try #require(series.first { $0.name == "checkout" })
        #expect(checkout.points.map(\.value) == [7])
        #expect(
            checkout.points.map(\.date) == [TestDate.reference.addingTimeInterval(10 * .hour)])
    }

    @Test("Session records round-trip their captured environment")
    func sessionEnvironmentRoundTrip() async throws {
        var record = makeSessionRecord(id: "s-1", device: "a", day: 0)
        record["build_number"] = "412"
        record["os_version"] = "iOS 17.4"
        record["locale"] = "en_US"
        record["channel"] = "TestFlight"
        try await database.write(record: record)

        let query = RecordQuery(recordType: Session.self)
        let chunk = try await database.read(
            matching: query, fields: ["build_number", "os_version", "locale", "channel"])
        let read = try #require(chunk.records.first)

        #expect(read["build_number"] == "412")
        #expect(read["os_version"] == "iOS 17.4")
        #expect(read["locale"] == "en_US")
        #expect(read["channel"] == "TestFlight")
    }

    @Test("Device records round-trip the hardware model")
    func deviceModelRoundTrip() async throws {
        try await database.write(record: makeDeviceRecord(id: "d-1", model: "iPhone16,1"))

        let query = RecordQuery(recordType: Device.self)
        let chunk = try await database.read(matching: query, fields: ["device_id", "model"])
        let record = try #require(chunk.records.first)

        #expect(record["device_id"] == "d-1")
        #expect(record["model"] == "iPhone16,1")
    }

    @Test("Home moves each returning device to its last visit day without reading sessions")
    func lastVisitDays() async throws {
        let cloud = ScoutDBTesting.InMemoryDatabase()
        let reader = NativeDatabase.inMemory(cloud: cloud)
        let start = TestDate.reference
        let window = start..<start.addingDay(30)

        try await reader.write(records: [
            makeGap(device: "a", day: 0, gap: 30),
            makeGap(device: "a", day: 29, gap: 29),
            makeGap(device: "b", day: 0, gap: 30),
            makeGap(device: "b", day: 2, gap: 2),
            makeGap(device: "b", day: 29, gap: 27),
            makeGap(device: "c", day: 0, gap: 1),
            makeGap(device: "c", day: 30, gap: 30),
            makeSessionRecord(id: "legacy", device: UUID().uuidString, day: 5),
        ])
        cloud.resetRequests()

        let database: any DeviceReader = reader
        let counts = try await database.deviceCountsByLastDay(in: window)
        #expect(counts == [start: 1, start.addingDay(29): 2])
        #expect(cloud.requests[.query] == 0)
        #expect(cloud.requests[.fetch] == 3)
    }

    @Test("Missing gaps never trigger a session read or a negative device count")
    func missingVisits() async throws {
        let cloud = ScoutDBTesting.InMemoryDatabase()
        let reader = NativeDatabase.inMemory(cloud: cloud)
        let start = TestDate.reference
        let window = start..<start.addingDay(30)
        try await reader.write(record: makeSessionRecord(id: "s", device: UUID().uuidString, day: 3))
        cloud.resetRequests()

        // The first read checks the missing index head again before creating it.
        #expect(try await reader.deviceCountsByLastDay(in: window).isEmpty)
        #expect(cloud.requests[.fetch] == 2)
        #expect(cloud.requests[.conditionalSave] == 1)
        #expect(cloud.requests[.query] == 0)

        try await reader.write(records: (0..<401).map { makeGap(device: "d-\($0)", day: 4, gap: 1) })
        cloud.resetRequests()
        let counts = try await reader.deviceCountsByLastDay(in: window)
        #expect(counts == [start.addingDay(4): 401])
        #expect(cloud.requests[.fetch] == 3)
        #expect(cloud.requests[.query] == 0)
    }

    @Test("Devices carry the model of a device first seen long before the range")
    func deviceModelBeforeRange() async throws {
        var device = makeDeviceRecord(id: "a", model: "iPhone16,1")
        device["date"] = TestDate.reference.addingTimeInterval(-400 * .day)
        try await database.write(record: device)
        try await database.write(record: makeSessionRecord(id: "s-1", device: "a", day: 0, os: "iOS 17.4"))

        let range = TestDate.reference..<TestDate.reference.addingTimeInterval(.day)
        let devices = try await database.devices(in: range)

        #expect(devices.map(\.deviceID) == ["a"])
        #expect(devices.first?.model == "iPhone16,1")
        #expect(devices.first?.osVersion == "iOS 17.4")
    }

    @Test("Devices read the model only for devices active in the range")
    func deviceModelsInRange() async throws {
        try await database.write(record: makeDeviceRecord(id: "a", model: "iPhone16,1"))
        try await database.write(record: makeDeviceRecord(id: "b", model: "iPad14,1"))
        try await database.write(record: makeSessionRecord(id: "s-1", device: "a", day: 0))
        try await database.write(record: makeSessionRecord(id: "s-2", device: "c", day: 0))

        let range = TestDate.reference..<TestDate.reference.addingTimeInterval(.day)
        let devices = try await database.devices(in: range)

        #expect(devices.map(\.deviceID) == ["a", "c"])
        #expect(devices.map(\.model) == ["iPhone16,1", nil])
    }

    @Test("Activity derives DAU, WAU, and MAU from visit markers")
    func activity() async throws {
        try await database.write(record: makeVisitRecord(device: "a", day: 0))
        try await database.write(record: makeVisitRecord(device: "b", day: 0))
        try await database.write(record: makeVisitRecord(device: "a", day: 1))

        let range = TestDate.reference..<TestDate.reference.addingTimeInterval(2 * .day)
        let points = try await database.activity(in: range)

        #expect(points.count == 2)
        #expect(points.first?.dau == 2)
        #expect(points.last?.dau == 1)
        #expect(points.last?.wau == 2)
        #expect(points.last?.mau == 2)
    }

    @Test("Activity reads visit markers only, not sessions")
    func activityIgnoresSessions() async throws {
        try await database.write(record: makeSessionRecord(id: "s-1", device: "a", day: 0))

        let range = TestDate.reference..<TestDate.reference.addingTimeInterval(2 * .day)

        #expect(try await database.activity(in: range).isEmpty)
    }
}

func makeEventRecord(id: String, name: String) -> Record {
    var record = Record(recordType: EventEntry.recordType, recordID: id)
    record["name"] = name
    record["level"] = "info"
    record["params"] = Data("{}".utf8)
    record["param_count"] = Int64(2)
    record["date"] = TestDate.reference.addingTimeInterval(10 * .hour)
    record["uuid"] = id
    record["session_id"] = "session-1"
    record["device_id"] = "device-1"
    record["install_id"] = "install-1"
    record["launch_id"] = "launch-1"
    return record
}

func makeMetricRecord(id: String, name: String, value: Int64) -> Record {
    var record = Record(recordType: IntMetricsEntry.recordType, recordID: id)
    record["name"] = name
    record["category"] = "timer"
    record["value"] = value
    record["date"] = TestDate.reference.addingTimeInterval(10 * .hour)
    record["session_id"] = "session-1"
    return record
}

@Suite("Schema bootstrap healing")
struct SchemaBootstrapTests {
    let cloud = ScoutDBTesting.InMemoryDatabase()
    let registry: SchemaRegistry
    let store: EntityStore

    init() {
        registry = SchemaRegistry(database: cloud)
        store = EntityStore(database: cloud, registry: registry)
    }

    // Built the way Backend.cloudKit builds it — the catalog is published
    // before the store is handed to a read or a write.
    private var database: NativeDatabase {
        let registration = Task { try await CatalogEntry.publishAll(into: store, registry: registry) }

        return NativeDatabase {
            try await registration.value
            return .init(store: store, registry: registry)
        }
    }

    // Simulates the schema an older app published: Device without `model`.
    private func publishStaleDeviceSchema() async throws {
        let entry = try #require(CatalogEntry.entries.first { $0.entity == DeviceEntry.recordType })

        var stale = store.schema(entry.entity)
        for field in entry.fields where field.name != "model" {
            stale = stale.field(field.name, field.type, .ungrouped)
        }
        try await stale.create()
    }

    @Test("A stale published Device schema without model heals into one that carries it")
    func staleSchemaHealing() async throws {
        try await publishStaleDeviceSchema()

        let database = database
        try await database.write(record: makeDeviceRecord(id: "d-1", model: "iPhone16,1"))

        let chunk = try await database.read(
            matching: RecordQuery(recordType: Device.self), fields: ["device_id", "model"])
        #expect(chunk.records.first?["model"] == "iPhone16,1")

        let healed = try await registry.schema(for: DeviceEntry.recordType)
        #expect(healed.fields.contains { $0.name == "model" })
    }

    @Test("A session count updates in place and stays absent on older records")
    func sessionEventCount() async throws {
        var stale = store.schema(SessionEntry.recordType)
        for field in CatalogEntry.session.fields where field.name != "event_count" {
            stale = stale.field(field.name, field.type, .ungrouped)
        }
        try await stale.create()
        try await store.write([.init(values: ["start_date": .date(TestDate.reference)], uuid: "legacy")], entity: SessionEntry.recordType)

        let database = database
        let legacy = try await database.lookup(recordName: "legacy", fields: ["start_date", "event_count"])
        #expect(legacy["start_date"] == TestDate.reference)
        #expect(legacy.fields["event_count"] == nil)

        var record = makeSessionRecord(id: "fresh", device: "a", day: 0)
        for count in [0, 1_201] {
            record["event_count"] = count
            try await database.write(record: record)
            let session = try await database.lookup(recordName: record.recordID, fields: ["event_count"])
            #expect(session["event_count"] == count)
        }

        try await stale.update()
        try await CatalogEntry.session.publish(into: store, registry: registry)
        let schema = try await registry.schema(for: SessionEntry.recordType)
        #expect(CatalogEntry.session.matches(schema))
        let restored = try await database.lookup(recordName: record.recordID, fields: ["event_count"])
        #expect(restored["event_count"] == 1_201)
    }

    @Test("Devices still report activity when the published Session schema has no device OS aggregate")
    func devicesWithoutOSAggregate() async throws {
        try await store.schema(SessionEntry.recordType)
            .field("start_date", .timestamp)
            .field("device_id", .string)
            .count(by: "device_id", at: "start_date", parts: CatalogEntry.devicePageParts)
            .create()
        try await CatalogEntry.crash.publish(into: store, registry: registry)
        try await CatalogEntry.device.publish(into: store, registry: registry)

        let date = TestDate.reference.addingTimeInterval(.hour)
        try await store.write(
            [.init(values: ["start_date": .date(date), "device_id": .string("a")], uuid: "s-1")],
            entity: SessionEntry.recordType
        )

        let database = NativeDatabase { .init(store: store, registry: registry) }
        try await database.write(record: makeDeviceRecord(id: "a", model: "iPhone16,1"))

        let devices = try await database.devices(in: TestDate.reference..<TestDate.reference.addingTimeInterval(.day))
        #expect(devices.count == 1)
        let device = try #require(devices.first)
        #expect(device.deviceID == "a")
        #expect(device.model == "iPhone16,1")
        #expect(device.sessions == 1)
        #expect(device.osVersion == nil)
    }

    @Test("A schema nothing ever published is created on the first write")
    func firstLaunchPublishes() async throws {
        let database = database
        try await database.write(record: makeDeviceRecord(id: "d-1", model: "iPhone16,1"))

        let chunk = try await database.read(
            matching: RecordQuery(recordType: Device.self), fields: ["device_id", "model"])
        #expect(chunk.records.first?["model"] == "iPhone16,1")
    }
}

func makeDeviceRecord(id: String, model: String) -> Record {
    var record = Record(recordType: DeviceEntry.recordType, recordID: id)
    record["date"] = TestDate.reference
    record["device_id"] = id
    record["model"] = model
    return record
}

private func makeGap(device: String, day: Int, gap: Int) -> Record {
    var record = Record(recordType: VisitGapEntry.recordType, recordID: "\(device)-\(day)")
    record["date"] = TestDate.reference.addingDay(day).addingTimeInterval(.hour)
    record["device_id"] = device
    record["gap"] = String(gap)
    return record
}

func makeVisitRecord(device: String, day: Int) -> Record {
    var record = Record(recordType: VisitEntry.recordType, recordID: "\(device)-\(day)")
    record["date"] = TestDate.reference.addingTimeInterval(TimeInterval(day) * .day + .hour)
    record["device_id"] = device
    record["install_id"] = "install-\(device)"
    return record
}

func makeSessionRecord(id: String, device: String, day: Int, os: String? = nil) -> Record {
    var record = Record(recordType: SessionEntry.recordType, recordID: id)
    record["start_date"] = TestDate.reference.addingTimeInterval(TimeInterval(day) * .day + .hour)
    record["end_date"] = TestDate.reference.addingTimeInterval(TimeInterval(day) * .day + 2 * .hour)
    record["session_id"] = id
    record["app_version"] = "1.2.0"
    record["device_id"] = device
    record["install_id"] = "install-\(device)"
    record["os_version"] = os
    return record
}
