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
@testable import Support

@MainActor
struct AlertEventReadTests {
    private let now = Date(year: 2026, month: 6, day: 11, hour: 14)
    private let cloud = ScoutDBTesting.InMemoryDatabase()
    private let native: NativeDatabase
    private let alerts = AlertRegistry(defaults: UserDefaults(suiteName: UUID().uuidString)!)

    init() async throws {
        let registry = SchemaRegistry(database: cloud)
        let store = EntityStore(database: cloud, registry: registry)
        try await CatalogEntry.event.publish(into: store, registry: registry)
        native = NativeDatabase { .init(store: store, registry: registry) }

        var records = (25...48).map { makeEvent("A", hoursAgo: $0) }
        records += [makeEvent("A", hoursAgo: 24), makeEvent("A", hoursAgo: 1), makeEvent("B", hoursAgo: 0)]
        records += [makeEvent("B", hoursAgo: 2), makeEvent("Other", hoursAgo: 1)]
        try await native.write(records: records)
        cloud.resetRequests()
    }

    @Test func selectedNames() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let cache = RecordCache(storage: RecordCacheStorage(directory: directory))
        let database = CachingDatabase(base: native, scope: "test", cache: cache, now: { [now] in now }, types: [])
        let engine = AlertEngine(registry: alerts, notifier: nil)

        let rules = ["A", "B", "Missing"].map {
            AlertRule(metric: .eventCount(name: $0), condition: AlertCondition(comparison: .below, reference: .constant(1)))
        }
        let repeated = AlertRule(metric: rules[0].metric, condition: AlertCondition(comparison: .above, reference: .constant(0)))
        try alerts.save(rules + [repeated])

        for reader: any SeriesReader in [native, database, database] {
            cloud.resetRequests()
            let statuses = try await engine.statuses(in: reader, now: now)
            #expect(cloud.requests.total == 2)
            #expect(cloud.requests.records == 3)
            #expect(cloud.requests[.query] == 0)
            #expect(cloud.requests[.continuation] == 0)

            try #require(statuses.map(\.rule) == rules + [repeated])
            #expect(statuses.map(\.outcome.shouldNotify) == [false, true, true, true])
            #expect(statuses[0].reading == statuses[3].reading)
            #expect(statuses[0].reading.baseline == 1)
            #expect(statuses[0].reading.recent == [1] + Array(repeating: 0, count: 22) + [1])
            #expect(statuses[1].reading.recent.suffix(2) == [1, 0])
            #expect(statuses[2].reading == MetricReading(baseline: 0, recent: Array(repeating: 0, count: 24)))
        }
    }

    @Test func emptyAndSingleName() async throws {
        let engine = AlertEngine(registry: alerts, notifier: nil)
        #expect(try await engine.statuses(in: native, now: now).isEmpty)
        #expect(cloud.requests.total == 0)

        let rule = AlertRule(metric: .eventCount(name: "B"), condition: AlertCondition(comparison: .above, reference: .constant(0)))
        try alerts.save([rule])
        let statuses = try await engine.statuses(in: native, now: now.addingHour(1))
        #expect(statuses.first?.reading.recent.last == 1)
        #expect(cloud.requests.total == 2)
        #expect(cloud.requests.records == 2)
    }

    @Test func repeatedMissingName() async throws {
        let engine = AlertEngine(registry: alerts, notifier: nil)
        let rules = [AlertCondition.Comparison.below, .above].map {
            AlertRule(metric: .eventCount(name: "Missing"), condition: AlertCondition(comparison: $0, reference: .constant(1)))
        }
        try alerts.save(rules)

        let statuses = try await engine.statuses(in: native, now: now)
        let empty = MetricReading(baseline: 0, recent: Array(repeating: 0, count: 24))
        #expect(statuses.map(\.reading) == [empty, empty])
        #expect(statuses.map(\.outcome.shouldNotify) == [true, false])
        #expect(cloud.requests.total == 2)
        #expect(cloud.requests.records == 1)
    }

    @Test func vectorBatches() async throws {
        let names = Set((1...400).map { "Missing-\($0)" } + ["B"])
        let query = EventSeriesBatchQuery(names: names, bucket: .hour, range: now.addingHour(-48)..<now)
        let series = try await native.eventSeries(matching: query)

        #expect(series.map(\.name) == ["B"])
        #expect(cloud.requests.total == 3)
        #expect(cloud.requests.records == 2)
        #expect(cloud.requests[.query] == 0)
    }

    @Test func frozenNames() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let cache = RecordCache(storage: RecordCacheStorage(directory: directory))
        let database = CachingDatabase(base: native, scope: "test", cache: cache, now: { [now] in now.addingWeek(4) }, types: [])
        let range = now.addingHour(-48)..<now

        for (names, requests) in [(["A", "B"], 2), (["B", "A"], 0), (["A,B"], 2)] {
            cloud.resetRequests()
            let query = EventSeriesBatchQuery(names: Set(names), bucket: .hour, range: range)
            let series = try await database.eventSeries(matching: query)
            #expect(series.map(\.name) == (names.count == 2 ? ["A", "B"] : []))
            #expect(cloud.requests.total == requests)
        }
    }

    @Test func readFailure() async throws {
        let rule = AlertRule(metric: .eventCount(name: "A"), condition: AlertCondition(comparison: .below, reference: .constant(1)))
        try alerts.save([rule])
        let engine = AlertEngine(registry: alerts, notifier: nil)
        cloud.errors = [URLError(.notConnectedToInternet)]

        await #expect(throws: URLError.self) {
            try await engine.run(in: native)
        }
        #expect(try alerts.state(for: rule) == .armed)
    }

    private func makeEvent(_ name: String, hoursAgo: Int) -> Scout.Record {
        var record = Scout.Record(recordType: EventEntry.recordType, recordID: "\(name)-\(hoursAgo)")
        record["name"] = name
        record["date"] = now.addingHour(-hoursAgo)
        record["session_id"] = "test"
        return record
    }
}
