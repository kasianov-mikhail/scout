//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import Foundation
import Scout
import Testing

@testable import ScoutUI
@testable import Support

@MainActor
@Suite("NetworkProvider")
struct NetworkProviderTests {
    let base = Calendar.current.startOfDay(for: .now)

    @Test("fetchIfNeeded builds a report from latency and status series")
    func fetchesReport() async throws {
        let database = CategoryDatabaseStub(series: [
            makeSeries(name: "GET /a", category: "status_2xx", points: [(base, 10)]),
            makeSeries(name: "GET /a", category: "timer_le_1", points: [(base, 10)]),
            makeSeries(name: "POST /b", category: "status_5xx", points: [(base, 2)]),
            makeSeries(name: "plain_timer", category: "timer_le_1", points: [(base, 9)]),
        ])

        let provider = NetworkProvider()
        await provider.fetchIfNeeded(in: database)

        let report = try #require(try provider.result?.get())
        let range = base..<base.adding(.day)

        #expect(report.endpoints(in: range).map(\.name) == ["GET /a", "POST /b"])
        #expect(report.distributions["GET /a"] != nil)
        #expect(report.distributions["plain_timer"] == nil)
    }

    @Test("fetchIfNeeded requests today's hourly int points in one read")
    func requestsTodayOnce() async throws {
        let database = CategoryDatabaseStub(series: [])

        let provider = NetworkProvider()
        await provider.fetchIfNeeded(in: database)

        let query = try #require(database.queries.first)
        #expect(database.queries.count == 1)
        #expect(query.name == nil)
        #expect(query.category == nil)
        #expect(query.values == .int)
        #expect(query.reduce == .sum)
        #expect(query.range == Period.today.initialRange)
        #expect(query.bucket == .hour)
    }

    @Test("fetchIfNeeded ignores series outside the latency and status categories")
    func ignoresOtherCategories() async throws {
        let network = [
            makeSeries(name: "GET /a", category: "status_2xx", points: [(base, 10)]),
            makeSeries(name: "GET /a", category: "status_4xx", points: [(base, 3)]),
            makeSeries(name: "GET /a", category: "timer_le_100", points: [(base, 13)]),
            makeSeries(name: "POST /b", category: "status_5xx", points: [(base, 2)]),
        ]
        let other = [
            makeSeries(name: "GET /a", category: "recorder_le_10", points: [(base, 7)]),
            makeSeries(name: "GET /a", category: nil, points: [(base, 40)]),
            makeSeries(name: "POST /b", category: "counter_reset", points: [(base, 1)]),
        ]
        let database = CategoryDatabaseStub(series: network + other)

        let provider = NetworkProvider()
        await provider.fetchIfNeeded(in: database)

        let report = try #require(try provider.result?.get())
        let expected = NetworkReport(series: network, bucket: .hour)
        let range = base..<base.adding(.day)

        #expect(database.queries.count == 1)
        #expect(report.endpoints(in: range).map(\.name) == expected.endpoints(in: range).map(\.name))
        #expect(report.endpoints(in: range).map(\.requests) == expected.endpoints(in: range).map(\.requests))
        #expect(report.statusBreakdown(range: range) == expected.statusBreakdown(range: range))
        #expect(report.percentiles(in: range) == expected.percentiles(in: range))
    }

    @Test("A week root query asks for daily points")
    func weekQuery() {
        let now = Date(year: 2026, month: 10, day: 25)
        let provider = NetworkProvider(query: NetworkQuery(range: .week, now: now))

        #expect(provider.query.bucket == .day)
        #expect(provider.query.range == NetworkRange.week.range(now: now))
    }

    @Test("A detail year query asks for daily points of one endpoint")
    func detailYearQuery() {
        let now = Date(year: 2026, month: 10, day: 25)
        let provider = NetworkProvider(query: NetworkQuery(range: .year, name: "GET /a", detailed: true, now: now))

        #expect(provider.query.name == "GET /a")
        #expect(provider.query.bucket == .day)
        #expect(provider.query.range == NetworkRange.year.range(now: now))
    }

    @Test("fetchIfNeeded surfaces database errors")
    func surfacesErrors() async {
        let provider = NetworkProvider()
        await provider.fetchIfNeeded(in: ThrowingDatabaseStub())

        guard case .failure = provider.result else {
            Issue.record("Expected a failure result")
            return
        }
    }

    @Test("An endpoint is ready before the first read and matches a separate filtered query", arguments: [NetworkRange.today, .yesterday, .week, .month])
    func reusesOverview(range: NetworkRange) async throws {
        let now = Date(year: 2026, month: 10, day: 25, hour: 10)
        let query = NetworkQuery(range: range, now: now)
        let start = query.range.lowerBound
        let next = start.adding(range.pointComponent)

        let database = CategoryDatabaseStub(series: [
            makeSeries(name: "GET /a", category: "status_2xx", points: [(start, 90), (next, 7)]),
            makeSeries(name: "GET /a", category: "status_5xx", points: [(next, 3)]),
            makeSeries(name: "GET /a", category: "timer_le_1", points: [(start, 85)]),
            makeSeries(name: "GET /a", category: "timer_le_100", points: [(start, 5), (next, 8)]),
            makeSeries(name: "GET /a", category: "timer_le_inf", points: [(next, 2)]),

            makeSeries(name: "POST /b", category: "timer_le_25", points: [(start, 800)]),
            makeSeries(name: "POST /b", category: "status_4xx", points: [(start, 800)]),
        ])

        let overview = NetworkProvider(query: query, now: { now })
        await overview.load(range, in: database)
        let detail = NetworkProvider(endpoint: "GET /a", range: range, overview: overview)
        let report = try #require(try detail.result?.get())
        await detail.load(range, in: database)
        #expect(database.queries.count == 1)

        let expected = try await NetworkProvider(query: detail.query).fetch(in: database)
        #expect(database.queries.count == 2)
        #expect(report.distributions == expected.distributions)
        #expect(report.statuses == expected.statuses)
        #expect(report.percentiles(in: query.range) == expected.percentiles(in: query.range))
        #expect(report.summary(in: query.range).requests == 100)

        let rows = report.rows(name: "GET /a", range: query.range, component: range.pointComponent, now: now)
        let direct = expected.rows(name: "GET /a", range: query.range, component: range.pointComponent, now: now)
        #expect(rows.map(\.requests) == direct.map(\.requests))
        #expect(rows.map(\.successRate?.value) == direct.map(\.successRate?.value))
        #expect(rows.map(\.p99) == direct.map(\.p99))
    }

    @Test("A weekly year needs daily points, and an hour always needs its own query")
    func detailGranularity() async throws {
        let database = CategoryDatabaseStub(series: [])
        let overview = NetworkProvider(query: NetworkQuery(range: .year))
        await overview.load(.year, in: database)
        let detail = NetworkProvider(endpoint: "GET /a", range: .year, overview: overview)
        #expect(detail.isLoading)
        await detail.load(.year, in: database)

        #expect(database.queries.map(\.bucket) == [.week, .day])
        #expect(database.queries.last?.name == "GET /a")
        #expect(database.queries.last?.range == overview.query.range)
        let report = try #require(try detail.result?.get())
        #expect(report.isEmpty)

        let start = base.startOfHour
        let hour = NetworkProvider(query: NetworkQuery(hour: start, name: "GET /a"))
        await hour.fetchIfNeeded(in: database)
        #expect(database.queries.count == 3)
        #expect(database.queries.last?.range == start..<start.adding(.hour))
    }

    @Test("A different filter, partial range, incompatible report or failed overview cannot supply an endpoint")
    func misses() async throws {
        let query = NetworkQuery(range: .week)
        let report = NetworkReport(series: [], bucket: .day)

        let sources = [
            NetworkProvider(.success(report), query: NetworkQuery(range: .week, name: "POST /b")),
            NetworkProvider(.success(report), query: NetworkQuery(name: nil, bucket: .day, range: query.range.lowerBound..<query.range.upperBound.addingDay(-1))),
            NetworkProvider(.success(NetworkReport(series: [], bucket: .week)), query: query),
            NetworkProvider(.failure(ThrowingDatabaseStub.Failure()), query: query),
        ]

        for source in sources {
            let detail = NetworkProvider(endpoint: "GET /a", range: .week, overview: source)
            #expect(detail.isLoading)
            await detail.load(.week, in: ThrowingDatabaseStub())
            #expect(detail.error != nil)

            let database = CategoryDatabaseStub(series: [])
            await detail.fetchAgain(in: database)
            #expect(database.queries.count == 1)
            #expect(database.queries.first?.name == "GET /a")
            #expect(try detail.result?.get().isEmpty == true)
        }
    }

    @Test("Revalidation keeps the previous result on failure and replaces it on success")
    func refresh() async throws {
        var now = Date(year: 2026, month: 10, day: 25, hour: 10)
        let source = NetworkProvider(query: NetworkQuery(range: .today, now: now), now: { now })
        let database = CategoryDatabaseStub(series: [makeSeries(name: "GET /a", category: "status_2xx", points: [(now, 7)])])
        await source.load(.today, in: database)
        now = now.addingTimeInterval(12)
        let detail = NetworkProvider(endpoint: "GET /a", range: .today, overview: source)

        #expect(try detail.result?.get().summary(in: detail.query.range).requests == 7)
        await detail.load(.today, in: ThrowingDatabaseStub())
        #expect(try detail.result?.get().summary(in: detail.query.range).requests == 7)

        let updated = CategoryDatabaseStub(series: [makeSeries(name: "GET /a", category: "status_2xx", points: [(now.startOfHour, 11)])])
        await detail.load(.today, in: updated)
        #expect(updated.queries.count == 1)
        #expect(try detail.result?.get().summary(in: detail.query.range).requests == 11)
    }

    @Test("An hour change refreshes immediately and a new UTC day or selection invalidates coverage")
    func rollover() async throws {
        var now = Date(year: 2026, month: 10, day: 25, hour: 23).addingTimeInterval(-1)
        let source = NetworkProvider(query: NetworkQuery(range: .today, now: now), now: { now })
        let database = CategoryDatabaseStub(series: [])
        await source.load(.today, in: database)

        now = now.addingTimeInterval(1)
        let detail = NetworkProvider(endpoint: "GET /a", range: .today, overview: source)
        await detail.load(.today, in: database)
        #expect(database.queries.count == 2)

        now = now.adding(.hour)
        #expect(NetworkProvider(endpoint: "GET /a", range: .today, overview: source).isLoading)
        await detail.load(.today, in: database)
        await detail.load(.month, in: database)
        try #require(database.queries.count == 4)
        #expect(database.queries[2].range == NetworkRange.today.range(now: now))
        #expect(detail.query == NetworkQuery(range: .month, name: "GET /a", detailed: true, now: now))
    }

    @Test("An outdated response cannot overwrite a later selection", arguments: [false, true])
    func supersededRequest(fails: Bool) async throws {
        let detail = NetworkProvider(endpoint: "GET /a", range: .today, overview: nil)
        let latest = CategoryDatabaseStub(series: [])

        let first = CategoryDatabaseStub(series: [makeSeries(name: "GET /a", category: "status_2xx", points: [(base, 7)])]) {
            await detail.load(.week, in: latest)
            if fails {
                throw ThrowingDatabaseStub.Failure()
            }
        }

        await detail.load(.today, in: first)
        #expect(first.queries.count == 1)
        #expect(latest.queries.count == 1)
        #expect(detail.query.bucket == .day)
        #expect(try detail.result?.get().isEmpty == true)
    }

    private func makeSeries(name: String, category: String?, points: [(Date, Int)]) -> MetricSeries {
        MetricSeries(
            name: name,
            category: category,
            points: points.map { date, count in
                MetricSeriesPoint(date: date, value: Double(count))
            }
        )
    }
}

private final class CategoryDatabaseStub: DatabaseReader, @unchecked Sendable {
    let series: [MetricSeries]
    let beforeResponse: @Sendable () async throws -> Void

    private let lock = NSLock()
    private var recorded: [MetricSeriesQuery] = []

    var queries: [MetricSeriesQuery] {
        lock.withLock { recorded }
    }

    init(series: [MetricSeries], beforeResponse: @escaping @Sendable () async throws -> Void = {}) {
        self.series = series
        self.beforeResponse = beforeResponse
    }

    func activity(in range: Range<Date>) async throws -> [ActivityPoint] {
        []
    }

    func retention(in range: Range<Date>) async throws -> [RetentionCohort] {
        []
    }

    func devices(in range: Range<Date>) async throws -> [DeviceActivity] {
        []
    }

    func deviceCounts(in ranges: [Range<Date>]) async throws -> [Int] {
        ranges.map { _ in 0 }
    }

    func incidentIndex(recordType: String, in range: Range<Date>) async throws -> IncidentIndex? {
        nil
    }

    func eventSeries(matching query: EventSeriesQuery) async throws -> [MetricSeries] {
        []
    }

    func lifecycleSeries(matching query: LifecycleSeriesQuery) async throws -> [MetricSeries] {
        []
    }

    func metricSeries(matching query: MetricSeriesQuery) async throws -> [MetricSeries] {
        lock.withLock { recorded.append(query) }
        try await beforeResponse()
        return series.filter {
            (query.name == nil || $0.name == query.name) && (query.category == nil || $0.category == query.category)
        }
    }

    func lookup(recordName: String, fields: [String]?) async throws -> Record {
        throw RecordNotFoundError()
    }

    func read(matching query: RecordQuery, fields: [String]?, limit: Int) async throws -> RecordChunk {
        RecordChunk(records: [], cursor: nil)
    }
}

private final class ThrowingDatabaseStub: DatabaseReader, @unchecked Sendable {
    struct Failure: Error {}

    func activity(in range: Range<Date>) async throws -> [ActivityPoint] {
        throw Failure()
    }

    func retention(in range: Range<Date>) async throws -> [RetentionCohort] {
        throw Failure()
    }

    func devices(in range: Range<Date>) async throws -> [DeviceActivity] {
        throw Failure()
    }

    func deviceCounts(in ranges: [Range<Date>]) async throws -> [Int] {
        throw Failure()
    }

    func incidentIndex(recordType: String, in range: Range<Date>) async throws -> IncidentIndex? {
        throw Failure()
    }

    func eventSeries(matching query: EventSeriesQuery) async throws -> [MetricSeries] {
        throw Failure()
    }

    func lifecycleSeries(matching query: LifecycleSeriesQuery) async throws -> [MetricSeries] {
        throw Failure()
    }

    func metricSeries(matching query: MetricSeriesQuery) async throws -> [MetricSeries] {
        throw Failure()
    }

    func lookup(recordName: String, fields: [String]?) async throws -> Record {
        throw Failure()
    }

    func read(matching query: RecordQuery, fields: [String]?, limit: Int) async throws -> RecordChunk {
        throw Failure()
    }
}
