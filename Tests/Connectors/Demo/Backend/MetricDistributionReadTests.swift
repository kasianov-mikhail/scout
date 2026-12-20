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
struct MetricDistributionReadTests {
    let now = Date(year: 2026, month: 6, day: 10, hour: 14)
    let name = "image|decode"

    @Test func timer() async throws {
        try await checkReads(LatencyHistogram.self, categories: LatencyBuckets.categories)
    }

    @Test func recorder() async throws {
        try await checkReads(RecorderHistogram.self, categories: RecorderBuckets.categories)
    }

    private func checkReads<H: QuantileHistogram>(_ type: H.Type, categories: [String]) async throws {
        let cloud = ScoutDBTesting.InMemoryDatabase()
        let registry = SchemaRegistry(database: cloud)
        let store = EntityStore(database: cloud, registry: registry)
        try await CatalogEntry.intMetric.publish(into: store, registry: registry)
        let native = NativeDatabase { .init(store: store, registry: registry) }

        var records = categories.map { makeRecord(category: $0, weeksAgo: 0) }
        records.append(makeRecord(category: categories[0], weeksAgo: 0, metric: "other"))
        for week in [1] + Array(65..<93) {
            records.append(makeRecord(category: categories[0], weeksAgo: week))
        }
        try await native.write(records: records)

        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let cache = RecordCache(storage: RecordCacheStorage(directory: directory))
        let database = CachingDatabase(base: native, scope: "test", cache: cache, now: { [now] in now }, types: [])
        let provider = MetricDistributionProvider<H>(name: name, categories: categories, range: .today, now: { now })

        cloud.resetRequests()
        await provider.load(.today, in: database)
        let today = try #require(provider.result).get()
        #expect(today.histograms.count == 1)
        #expect(today.histogram(range: .today, now: now).total == categories.count)
        #expect(cloud.requests.records == categories.count + 1)
        #expect(cloud.requests.total == 2)

        for (expectedRecords, expectedFetches) in [(categories.count + 30, 3), (categories.count + 2, 2)] {
            cloud.resetRequests()
            await provider.load(.year, in: database)
            let year = try #require(provider.result).get()
            #expect(year.histograms.count == 30)
            #expect(year.previousSummary(range: .year, now: now) != nil)

            #expect(cloud.requests[.query] == 0)
            #expect(cloud.requests[.continuation] == 0)
            #expect(cloud.requests.records == expectedRecords)
            #expect(cloud.requests.total == expectedFetches)
        }

        cloud.errors = [URLError(.notConnectedToInternet)]
        await provider.load(.yesterday, in: database)
        #expect(provider.error != nil)

        await provider.fetchAgain(in: database)
        let yesterday = try #require(provider.result).get()
        #expect(yesterday.isEmpty)
    }

    private func makeRecord(category: String, weeksAgo: Int, metric: String? = nil) -> Scout.Record {
        var record = Scout.Record(recordType: IntMetricsEntry.recordType, recordID: UUID().uuidString)
        record["name"] = metric ?? name
        record["category"] = category
        record["date"] = now.startOfDay.addingWeek(-weeksAgo)
        record["value"] = Int64(1)
        record["session_id"] = "test"

        return record
    }
}
