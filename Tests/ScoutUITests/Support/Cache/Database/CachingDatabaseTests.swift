//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import ConnectorSupport
import Foundation
import Scout
import Testing

@testable import ScoutUI

struct CachingDatabaseTests {
    let lower = Date(timeIntervalSince1970: 0)
    let upper = Date(timeIntervalSince1970: 4_000_000)

    var cutoff: Date {
        upper.startOfWeek.addingWeek(-1)
    }

    func makeDatabase(base: SpyDatabase, types: Set<String> = [Event.recordType]) throws -> CachingDatabase {
        let now = upper

        return CachingDatabase(
            base: base,
            scope: "test",
            cache: try makeRecordCache(),
            now: { now },
            types: types
        )
    }

    @Test("A literal asterisk never reuses cached history for all events")
    func literalEventName() async throws {
        let base = SpyDatabase()
        let database = try makeDatabase(base: base)
        let range = lower..<cutoff
        base.series = [MetricSeries(name: "login", category: nil, points: [MetricSeriesPoint(date: lower, value: 1)])]
        _ = try await database.eventSeries(matching: EventSeriesQuery(range: range))

        base.series = []
        let query = EventSeriesQuery(name: "*", range: range)
        let result = try await database.eventSeries(matching: query)

        #expect(result.isEmpty)
        #expect(base.seriesRanges == [range, range])
    }

    @Test("Writes reach the wrapped database untouched")
    func forwardsWrites() async throws {
        let base = SpyDatabase()
        let database = try makeDatabase(base: base)
        let first = Record(recordType: "Event", recordID: "event-1")
        let second = Record(recordType: "Event", recordID: "event-2")

        try await database.write(record: first)
        try await database.write(records: [second])

        #expect(base.written.map(\.recordID) == ["event-1", "event-2"])
    }

    @Test("Record queries pass through unchanged")
    func passesThroughOtherQueries() async throws {
        let base = SpyDatabase()
        let database = try makeDatabase(base: base)
        let query = RecordQuery(
            recordType: Event.self,
            filters: [
                RecordQuery.Filter(field: "date", op: .greaterThanOrEquals, value: .date(lower)),
                RecordQuery.Filter(field: "date", op: .lessThan, value: .date(upper)),
            ],
            sort: [RecordQuery.Sort(field: "date", ascending: false)]
        )

        _ = try await database.read(matching: query, fields: nil)
        _ = try await database.read(matching: query, fields: nil)

        #expect(base.queries.count == 2)
        #expect(base.queries.first?.filters == query.filters)
    }

    @Test("A repeated series request only fetches the live remainder")
    func seriesFetchesRemainderOnly() async throws {
        let base = SpyDatabase()
        let database = try makeDatabase(base: base)
        base.series = [
            MetricSeries(
                name: "2xx",
                category: "http_status",
                points: [
                    MetricSeriesPoint(date: Date(millisecondsSince1970: 1_000_000_000), value: 4),
                    MetricSeriesPoint(date: Date(millisecondsSince1970: 3_500_000_000), value: 7),
                ]
            )
        ]

        let query = MetricSeriesQuery(
            category: "http_status",
            values: .int,
            bucket: .hour,
            range: lower..<upper
        )
        let first = try await database.metricSeries(matching: query)
        let second = try await database.metricSeries(matching: query)

        #expect(base.seriesRanges == [lower..<upper, cutoff..<upper])
        #expect(first.count == 1)
        #expect(second.count == 1)
        #expect(second.first?.name == "2xx")
        #expect(second.first?.category == "http_status")
        #expect(second.first?.points.map(\.date) == first.first?.points.map(\.date))
        #expect(second.first?.points.map(\.value) == [4, 7])
    }

    @Test("A week series over a mid-week range keeps the first week on cold and warm loads")
    func seriesKeepsFirstPartialBucket() async throws {
        let base = SpyDatabase()
        let now = Date(timeIntervalSince1970: 20_000_000)
        let database = CachingDatabase(base: base, scope: "test", cache: try makeRecordCache(), now: { now }, types: [])
        let firstWeek = now.startOfWeek.addingWeek(-10)
        let lower = firstWeek.addingDay(3)
        let cutoff = now.startOfWeek.addingWeek(-1)
        base.series = [
            MetricSeries(
                name: "Purchase",
                category: nil,
                points: [
                    MetricSeriesPoint(date: firstWeek, value: 5),
                    MetricSeriesPoint(date: firstWeek.addingWeek(2), value: 7),
                ]
            )
        ]

        let query = EventSeriesQuery(bucket: .week, range: lower..<now)
        let cold = try await database.eventSeries(matching: query)
        let warm = try await database.eventSeries(matching: query)

        #expect(base.seriesRanges == [firstWeek..<now, cutoff..<now])
        #expect(cold.first?.points.map(\.date) == [firstWeek, firstWeek.addingWeek(2)])
        #expect(warm.first?.points.map(\.date) == [firstWeek, firstWeek.addingWeek(2)])
        #expect(warm.first?.points.map(\.value) == [5, 7])
    }

    @Test("A series span cached from a mid-bucket lower bound is refetched from the bucket start")
    func seriesReplacesUnalignedLowerSpan() async throws {
        let base = SpyDatabase()
        let now = Date(timeIntervalSince1970: 20_000_000)
        let cache = try makeRecordCache()
        let database = CachingDatabase(base: base, scope: "test", cache: cache, now: { now }, types: [])
        let firstWeek = now.startOfWeek.addingWeek(-10)
        let lower = firstWeek.addingDay(3)
        let cutoff = now.startOfWeek.addingWeek(-1)
        let query = EventSeriesQuery(bucket: .week, range: lower..<now)
        let later = [MetricSeries(name: "Purchase", category: nil, points: [MetricSeriesPoint(date: firstWeek.addingWeek(2), value: 7)])]
        await cache.store(later.cacheRecords, for: "test|series-v2|" + query.fingerprint, covering: lower..<cutoff)
        base.series = [
            MetricSeries(
                name: "Purchase",
                category: nil,
                points: [
                    MetricSeriesPoint(date: firstWeek, value: 5),
                    MetricSeriesPoint(date: firstWeek.addingWeek(2), value: 7),
                ]
            )
        ]

        let first = try await database.eventSeries(matching: query)
        let second = try await database.eventSeries(matching: query)

        #expect(base.seriesRanges == [firstWeek..<now, cutoff..<now])
        #expect(first.first?.points.map(\.value) == [5, 7])
        #expect(second.first?.points.map(\.value) == [5, 7])
    }

    @Test("A series span cached up to a mid-bucket upper bound drops its partial last bucket")
    func seriesRefetchesUnalignedUpperBucket() async throws {
        let base = SpyDatabase()
        let now = Date(timeIntervalSince1970: 20_000_000)
        let cache = try makeRecordCache()
        let database = CachingDatabase(base: base, scope: "test", cache: cache, now: { now }, types: [])
        let firstWeek = now.startOfWeek.addingWeek(-10)
        let partialWeek = firstWeek.addingWeek(2)
        let query = EventSeriesQuery(bucket: .week, range: firstWeek..<now)
        let stale = [
            MetricSeries(
                name: "Purchase",
                category: nil,
                points: [
                    MetricSeriesPoint(date: firstWeek, value: 5),
                    MetricSeriesPoint(date: partialWeek, value: 1),
                ]
            )
        ]
        await cache.store(stale.cacheRecords, for: "test|series-v2|" + query.fingerprint, covering: firstWeek..<partialWeek.addingDay(3))
        base.series = [MetricSeries(name: "Purchase", category: nil, points: [MetricSeriesPoint(date: partialWeek, value: 7)])]

        let series = try await database.eventSeries(matching: query)

        #expect(base.seriesRanges == [partialWeek..<now])
        #expect(series.first?.points.map(\.date) == [firstWeek, partialWeek])
        #expect(series.first?.points.map(\.value) == [5, 7])
    }

    @Test("A repeated activity request reads closed days from the cache and fetches the rest")
    func activityFetchesRemainderOnly() async throws {
        let base = SpyDatabase()
        let database = try makeDatabase(base: base)
        let early = lower.addingTimeInterval(.day)
        let late = cutoff.addingTimeInterval(.day)
        base.points = [
            ActivityPoint(date: early.millisecondsSince1970, dau: 3, wau: 5, mau: 8),
            ActivityPoint(date: late.millisecondsSince1970, dau: 2, wau: 4, mau: 9),
        ]

        let first = try await database.activity(in: lower..<upper)
        let second = try await database.activity(in: lower..<upper)

        #expect(base.activityRanges == [lower..<upper, cutoff..<upper])
        #expect(first.map(\.date) == [early.millisecondsSince1970, late.millisecondsSince1970])
        #expect(second.map(\.date) == first.map(\.date))
        #expect(second.map(\.mau) == [8, 9])
    }

    @Test("A repeated retention request reads closed cohorts from the cache and fetches the rest from a week start")
    func retentionFetchesRemainderOnly() async throws {
        let base = SpyDatabase()
        let now = Date(timeIntervalSince1970: 20_000_000)
        let database = CachingDatabase(base: base, scope: "test", cache: try makeRecordCache(), now: { now }, types: [])
        let frozenUpper = now.startOfWeek.addingWeek(-1).addingTimeInterval(-31 * .day).startOfWeek
        let closed = RetentionCohort(id: lower.startOfWeek.addingWeek(2), size: 4, retention: [1, 0.5, nil], segments: [])
        let open = RetentionCohort(id: frozenUpper.addingWeek(1), size: 2, retention: [1, nil, nil], segments: [])
        base.cohorts = [closed, open]

        let first = try await database.retention(in: lower..<now)
        let second = try await database.retention(in: lower..<now)

        #expect(base.retentionRanges == [lower.startOfWeek..<now, frozenUpper..<now])
        #expect(first == [closed, open])
        #expect(second == [closed, open])
    }

    @Test("Series caches are split by scalar type and category")
    func seriesSeparatesFingerprints() async throws {
        let base = SpyDatabase()
        let database = try makeDatabase(base: base)
        base.series = [
            MetricSeries(
                name: "latency",
                category: "http_latency",
                points: [MetricSeriesPoint(date: Date(millisecondsSince1970: 1_000_000_000), value: 0.2)]
            )
        ]

        _ = try await database.metricSeries(
            matching: MetricSeriesQuery(
                category: "http_latency",
                values: .double,
                bucket: .hour,
                range: lower..<upper
            )
        )
        _ = try await database.metricSeries(
            matching: MetricSeriesQuery(
                category: "http_status",
                values: .int,
                bucket: .hour,
                range: lower..<upper
            )
        )

        #expect(base.seriesRanges == [lower..<upper, lower..<upper])
    }

    @Test("Version-grouped series round-trip through the cache")
    func cachesVersionGroups() async throws {
        let base = SpyDatabase()
        let database = try makeDatabase(base: base)
        base.series = [
            MetricSeries(
                name: "Session",
                category: nil,
                version: "1.2.0",
                points: [MetricSeriesPoint(date: Date(millisecondsSince1970: 1_000_000_000), value: 4)]
            )
        ]
        let query = LifecycleSeriesQuery(name: Session.recordType, byVersion: true, range: lower..<upper)

        let first = try await database.lifecycleSeries(matching: query)
        let second = try await database.lifecycleSeries(matching: query)

        #expect(base.seriesRanges == [lower..<upper, cutoff..<upper])
        #expect(first.map(\.version) == ["1.2.0"])
        #expect(second.map(\.version) == ["1.2.0"])
        #expect(second.first?.points.map(\.value) == [4])
    }

    @Test("An event lookup is served from the cache after the first fetch")
    func cachesEventLookup() async throws {
        let base = SpyDatabase()
        let database = try makeDatabase(base: base)
        var event = Record(recordType: Event.recordType, recordID: "event-1")
        event.fields["params"] = .bytes(Data("payload".utf8))
        base.records = [event]

        let first = try await database.lookup(recordName: "event-1", fields: ["params"])
        let second = try await database.lookup(recordName: "event-1", fields: ["params"])

        #expect(first.fields == second.fields)
        #expect(second.recordType == Event.recordType)
        #expect(base.lookups == ["event-1"])
    }

    @Test("Lookups of mutable record types are not cached")
    func skipsMutableLookup() async throws {
        let base = SpyDatabase()
        let database = try makeDatabase(base: base)
        base.records = [Record(recordType: Session.recordType, recordID: "session-1")]

        _ = try await database.lookup(recordName: "session-1", fields: nil)
        _ = try await database.lookup(recordName: "session-1", fields: nil)

        #expect(base.lookups == ["session-1", "session-1"])
    }

    @Test("The immutable record types decide which lookups are cached")
    func honorsImmutableRecordTypes() async throws {
        let base = SpyDatabase()
        let database = try makeDatabase(base: base, types: [Session.recordType])
        base.records = [
            Record(recordType: Session.recordType, recordID: "session-1"),
            Record(recordType: Event.recordType, recordID: "event-1"),
        ]

        _ = try await database.lookup(recordName: "session-1", fields: nil)
        _ = try await database.lookup(recordName: "session-1", fields: nil)
        _ = try await database.lookup(recordName: "event-1", fields: nil)
        _ = try await database.lookup(recordName: "event-1", fields: nil)

        #expect(base.lookups == ["session-1", "event-1", "event-1"])
    }

    @Test("Lookups with different field sets are cached separately")
    func separatesLookupFields() async throws {
        let base = SpyDatabase()
        let database = try makeDatabase(base: base)
        base.records = [Record(recordType: Event.recordType, recordID: "event-1")]

        _ = try await database.lookup(recordName: "event-1", fields: ["params"])
        _ = try await database.lookup(recordName: "event-1", fields: nil)
        _ = try await database.lookup(recordName: "event-1", fields: nil)

        #expect(base.lookups == ["event-1", "event-1"])
    }
}

final class SpyDatabase: DatabaseReader, DatabaseWriter, @unchecked Sendable {
    var records: [Record] = []
    var written: [Record] = []
    var queries: [RecordQuery] = []
    var lookups: [String] = []
    var series: [MetricSeries] = []
    var seriesRanges: [Range<Date>] = []
    var points: [ActivityPoint] = []
    var activityRanges: [Range<Date>] = []
    var cohorts: [RetentionCohort] = []
    var retentionRanges: [Range<Date>] = []
    var deviceSessions: [Record] = []
    var deviceCrashes: [Record] = []
    var deviceRecords: [Record] = []
    private let deviceLock = NSLock()
    private var recordedDeviceRanges: [Range<Date>] = []

    var deviceRanges: [Range<Date>] {
        deviceLock.withLock { recordedDeviceRanges }
    }

    func read(matching query: RecordQuery, fields: [String]?, limit: Int) async throws -> RecordChunk {
        queries.append(query)
        // The cache never caches reads, so these tests only assert on the recorded
        // queries — the spy echoes back whatever rows it was seeded with, unfiltered.
        return RecordChunk(records: records, cursor: nil)
    }

    func write(record: Record) async throws {
        written.append(record)
    }

    func write(records: [Record]) async throws {
        written += records
    }

    func lookup(recordName: String, fields: [String]?) async throws -> Record {
        lookups.append(recordName)
        guard let record = records.first(where: { $0.recordID == recordName }) else {
            throw RecordNotFoundError()
        }
        return record
    }

    func activity(in range: Range<Date>) async throws -> [ActivityPoint] {
        activityRanges.append(range)
        return points.filter { range.lowerBound.startOfDay.millisecondsSince1970 <= $0.date && $0.date < range.upperBound.millisecondsSince1970 }
    }

    func retention(in range: Range<Date>) async throws -> [RetentionCohort] {
        retentionRanges.append(range)
        return cohorts.filter { range.contains($0.id) }
    }

    func devices(in range: Range<Date>) async throws -> [DeviceActivity] {
        deviceLock.withLock { recordedDeviceRanges.append(range) }

        return [DeviceActivity](
            devices: deviceRecords,
            sessions: deviceSessions.filter { range.contains($0["start_date"] ?? .distantPast) },
            crashes: deviceCrashes.filter { range.contains($0["date"] ?? .distantPast) }
        )
    }

    func resetDeviceRanges() {
        deviceLock.withLock { recordedDeviceRanges.removeAll() }
    }

    func incidentIndex(recordType: String, in range: Range<Date>) async throws -> IncidentIndex? {
        nil
    }

    func eventSeries(matching query: EventSeriesQuery) async throws -> [MetricSeries] {
        series(matching: query)
    }

    func lifecycleSeries(matching query: LifecycleSeriesQuery) async throws -> [MetricSeries] {
        series(matching: query)
    }

    func metricSeries(matching query: MetricSeriesQuery) async throws -> [MetricSeries] {
        series(matching: query)
    }

    private func series(matching query: some SeriesQuery) -> [MetricSeries] {
        deviceLock.withLock { seriesRanges.append(query.range) }
        // Like the real backends, widen the read to the start of the first bucket.
        let range = query.bucket.start(of: query.range.lowerBound)..<query.range.upperBound
        return series.compactMap { series in
            let points = series.points.filter { range.contains($0.date) }
            guard !points.isEmpty else { return nil }
            return MetricSeries(name: series.name, category: series.category, version: series.version, points: points)
        }
    }
}
