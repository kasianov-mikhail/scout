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
struct NetworkReadTests {
    let now = Date(year: 2026, month: 6, day: 10, hour: 14)
    let name = "GET /a|b"
    let cloud = ScoutDBTesting.InMemoryDatabase()
    let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)

    @Test(arguments: [false, true])
    func year(dense: Bool) async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let categories = LatencyBuckets.categories + StatusBuckets.categories
        let selected = dense ? categories : ["timer_le_1", "timer_le_inf", "status_2xx"]
        var records: [Scout.Record] = []

        for week in 0..<53 {
            let date = now.startOfDay.addingWeek(-week)
            records += selected.map { makeRecord($0, at: date) }

            if dense {
                records += categories.map { makeRecord($0, at: date, endpoint: "POST /b") }
                records.append(makeRecord("recorder_le_1", at: date))
            }
        }

        let database = try await makeDatabase(records)
        let query = NetworkQuery(range: .year, name: name, detailed: true, now: now)

        // The cache resumes on Sunday, so the mutable tail overlaps three Monday-based vectors per group.
        for (weeks, requests) in [(53, 4), (3, 2)] {
            let provider = NetworkProvider(query: query, now: { now })
            cloud.resetRequests()
            await provider.load(.year, in: database)
            let report = try #require(provider.result).get()

            #expect(report.bucket == .day)
            #expect(report.statusBreakdown(range: query.range).counts == (dense ? [53, 53, 53, 53] : [53, 0, 0, 0]))
            #expect(report.combined.histograms.count == 53)
            #expect(report.combined.histogram(in: query.range, bucket: .day).total == (dense ? 15 : 2) * 53)

            #expect(cloud.requests.total == requests)
            #expect(cloud.requests.records == 1 + weeks * selected.count)
            #expect(cloud.requests[.query] == 0)
            #expect(cloud.requests[.continuation] == 0)
        }
    }

    @Test func overviewAndHour() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }

        let database = try await makeDatabase([
            makeRecord("status_5xx", at: now.addingTimeInterval(-1)),
            makeRecord("timer_le_inf", at: now),
            makeRecord("status_2xx", at: now.addingTimeInterval(3_599)),
            makeRecord("status_4xx", at: now.adding(.hour)),
            makeRecord("status_3xx", at: now, endpoint: "POST /b"),
            makeRecord("recorder_le_1", at: now),
        ])

        let overview = NetworkProvider(query: NetworkQuery(range: .today, now: now), now: { now })
        await overview.load(.today, in: database)
        let report = try #require(overview.result).get()
        #expect(report.summary(in: overview.query.range).endpoints == 2)

        cloud.resetRequests()
        let detail = NetworkProvider(endpoint: name, range: .today, overview: overview)
        await detail.load(.today, in: database)
        #expect(try detail.result?.get().summary(in: detail.query.range).requests == 3)
        #expect(cloud.requests.total == 0)

        let hour = NetworkProvider(query: NetworkQuery(hour: now, name: name))
        await hour.fetchIfNeeded(in: database)
        let result = try #require(hour.result).get()

        #expect(result.statuses[name]?.breakdowns.count == 1)
        #expect(result.statusBreakdown(range: hour.query.range).counts == [1, 0, 0, 0])
        #expect(result.combined.histograms[now]?.counts.last == 1)
        #expect(cloud.requests.total == 2)
        #expect(cloud.requests.records == 5)

        cloud.resetRequests()
        let missing = NetworkProvider(query: NetworkQuery(hour: now, name: "GET /missing"))
        await missing.fetchIfNeeded(in: database)
        #expect(try missing.result?.get().isEmpty == true)
        #expect(cloud.requests.total == 2)
        #expect(cloud.requests.records == 1)
    }

    private func makeDatabase(_ records: [Scout.Record]) async throws -> CachingDatabase {
        let registry = SchemaRegistry(database: cloud)
        let store = EntityStore(database: cloud, registry: registry)
        try await CatalogEntry.intMetric.publish(into: store, registry: registry)
        let native = NativeDatabase { .init(store: store, registry: registry) }
        try await native.write(records: records)

        let cache = RecordCache(storage: RecordCacheStorage(directory: directory))
        return CachingDatabase(base: native, scope: "test", cache: cache, now: { [now] in now }, types: [])
    }

    private func makeRecord(_ category: String, at date: Date, endpoint: String? = nil) -> Scout.Record {
        var record = Scout.Record(recordType: IntMetricsEntry.recordType, recordID: UUID().uuidString)
        record["name"] = endpoint ?? name
        record["category"] = category
        record["date"] = date
        record["value"] = Int64(1)
        record["session_id"] = "test"

        return record
    }
}
