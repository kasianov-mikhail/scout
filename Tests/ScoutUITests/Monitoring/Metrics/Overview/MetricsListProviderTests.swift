//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import Testing

@testable import ScoutUI
@testable import Support

@MainActor
@Suite("MetricsListProvider")
struct MetricsListProviderTests {
    private let now = Date(year: 2026, month: 6, day: 10, hour: 9)

    @Test("Sparkline slices stop at the current moment")
    func sparklineSkipsFutureSlices() async throws {
        let database = ServerStub(metrics: [
            MetricSeries(
                name: "api_calls",
                category: "counter",
                points: [
                    MetricSeriesPoint(date: Date(year: 2026, month: 6, day: 10, hour: 0, minute: 30), value: 1),
                    MetricSeriesPoint(date: Date(year: 2026, month: 6, day: 10, hour: 8, minute: 40), value: 2),
                ]
            ),
            MetricSeries(
                name: "queue_depth",
                category: "meter",
                points: [
                    MetricSeriesPoint(date: Date(year: 2026, month: 6, day: 10, hour: 8, minute: 50), value: 7)
                ]
            ),
        ])
        let provider = MetricsListProvider(now: { now })

        await provider.fetchAgain(in: database)
        let tiles = try #require(provider.tiles)

        let counter = try #require(tiles.first { $0.name == "api_calls" })
        #expect(counter.value == 3)
        #expect(counter.series == [1, 0, 0, 0, 2])

        let meter = try #require(tiles.first { $0.name == "queue_depth" })
        #expect(meter.value == 7)
        #expect(meter.series.last == 7)
    }

    @Test("An overlapping load shares three reads and a warm refresh keeps the current tiles")
    func warmRefresh() async {
        let database = MetricsReader()
        let provider = MetricsListProvider(now: { now })
        let first = database.pause()
        let load = Task { await provider.fetchAgain(in: database) }
        await first.started.wait()
        #expect(provider.isLoading)

        let joined = Gate()
        let duplicate = Task {
            joined.open()
            await provider.fetchAgain(in: database)
        }
        await joined.wait()
        first.finish.open()
        await load.value
        await duplicate.value
        #expect(database.queries.count == 3)
        #expect(provider.tiles?.first?.value == 1)

        database.response = .success(2)
        let second = database.pause()
        let refresh = Task { await provider.fetchAgain(in: database) }
        await second.started.wait()
        #expect(!provider.isLoading)
        #expect(provider.tiles?.first?.value == 1)

        second.finish.open()
        await refresh.value
        #expect(provider.tiles?.first?.value == 2)
        #expect(database.queries.count == 6)
    }

    @Test("Cancelling either caller leaves the shared reads available to the other", arguments: [true, false])
    func sharedCancellation(cancelFirst: Bool) async {
        let database = MetricsReader()
        let provider = MetricsListProvider(now: { now })
        let pause = database.pause()
        let first = Task { await provider.fetchAgain(in: database) }
        await pause.started.wait()

        let joined = Gate()
        let second = Task {
            joined.open()
            await provider.fetchAgain(in: database)
        }
        await joined.wait()

        let cancelled = cancelFirst ? first : second
        let remaining = cancelFirst ? second : first
        cancelled.cancel()
        #expect(provider.isLoading)

        pause.finish.open()
        await cancelled.value
        await remaining.value

        #expect(!provider.isLoading)
        #expect(provider.error == nil)
        #expect(provider.tiles?.first?.value == 1)
        #expect(database.queries.count == 3)
    }

    @Test("An immediate return refreshes even an empty result without showing a placeholder")
    func repeatVisit() async {
        let database = MetricsReader()
        let provider = MetricsListProvider(now: { now })
        database.response = .success(nil)
        await provider.fetchAgain(in: database)
        #expect(database.queries.count == 3)

        database.response = .success(2)
        let refresh = database.pause()
        let visit = Task { await provider.fetchAgain(in: database) }
        await refresh.started.wait()
        #expect(database.queries.count == 6)
        #expect(provider.tiles?.isEmpty == true)
        #expect(!provider.isLoading)

        refresh.finish.open()
        await visit.value
        #expect(provider.tiles?.first?.value == 2)
        #expect(database.queries.count == 6)
    }

    @Test("A late response cannot replace a newer result after a round trip through another range")
    func rapidSwitch() async {
        let database = MetricsReader()
        let provider = MetricsListProvider(now: { now })
        let old = database.pause()
        let load = Task { await provider.fetchAgain(in: database) }
        await old.started.wait()

        provider.range = .week
        database.response = .success(nil)
        await provider.fetchAgain(in: database)
        #expect(provider.tiles?.isEmpty == true)
        #expect(database.queries.suffix(3).allSatisfy { $0.range == MetricRange.week.range(now: now) })

        provider.range = .today
        #expect(provider.isLoading)
        database.response = .success(3)
        await provider.fetchAgain(in: database)
        await old.releaseCancelledReads()
        await load.value
        #expect(provider.tiles?.first?.value == 3)

        provider.range = .week
        #expect(provider.tiles?.isEmpty == true)
        provider.range = .today
        #expect(provider.tiles?.first?.value == 3)
        #expect(database.queries.count == 9)
    }

    @Test("Midnight invalidates tiles and requests, including ranges with unchanged month bounds", arguments: MetricRange.allCases)
    func midnight(range: MetricRange) async {
        let database = MetricsReader()
        var date = now
        let provider = MetricsListProvider(range: range, now: { date })
        await provider.fetchAgain(in: database)
        let old = database.pause()
        let refresh = Task { await provider.fetchAgain(in: database) }
        await old.started.wait()

        date = date.addingDay()
        #expect(provider.isLoading)
        database.response = .success(3)
        await provider.fetchAgain(in: database)
        await old.releaseCancelledReads()
        await refresh.value

        #expect(provider.tiles?.first?.value == 3)
        #expect(database.queries.count == 9)
        #expect(database.queries.suffix(3).allSatisfy { $0.range == range.range(now: date) })
    }

    @Test("A response published after midnight keeps its original day")
    func midnightBeforePublication() async throws {
        let database = MetricsReader()
        var date = now
        let provider = MetricsListProvider(now: { date })
        let tiles = try await provider.fetch(in: database)

        date = date.addingDay()
        provider.result = .success(tiles)
        #expect(provider.isLoading)
        #expect(provider.tiles == nil)

        database.response = .success(2)
        await provider.fetchAgain(in: database)
        #expect(provider.tiles?.first?.value == 2)
        #expect(database.queries.count == 6)
    }

    @Test("Cancelled reads cannot publish a success or error, even if the reader ignores cancellation", arguments: [true, false])
    func cancelled(fails: Bool) async {
        let database = MetricsReader()
        let provider = MetricsListProvider(now: { now })
        await provider.fetchAgain(in: database)
        database.response = fails ? .failure(URLError(.timedOut)) : .success(2)
        let old = database.pause()
        let refresh = Task { await provider.fetchAgain(in: database) }
        await old.started.wait()

        refresh.cancel()
        await refresh.value
        await old.releaseCancelledReads()
        #expect(provider.tiles?.first?.value == 1)
        #expect(provider.error == nil)
        #expect(provider.refreshError == nil)

        database.response = .success(3)
        await provider.fetchAgain(in: database)
        #expect(provider.tiles?.first?.value == 3)
        #expect(database.queries.count == 9)
    }

    @Test("A failed refresh preserves only its own tiles and permits immediate retry")
    func errorsAndRetry() async {
        let database = MetricsReader()
        let provider = MetricsListProvider(now: { now })
        database.response = .failure(URLError(.notConnectedToInternet))
        await provider.fetchAgain(in: database)
        #expect(provider.error != nil)
        #expect(provider.tiles == nil)
        #expect(!provider.isLoading)

        database.response = .success(1)
        await provider.fetchAgain(in: database)
        #expect(provider.error == nil)
        database.response = .failure(URLError(.timedOut))
        await provider.fetchAgain(in: database)
        #expect(provider.error == nil)
        #expect(provider.refreshError != nil)
        #expect(provider.tiles?.first?.value == 1)

        provider.range = .month
        #expect(provider.isLoading)
        #expect(provider.error == nil)
        #expect(provider.refreshError == nil)

        provider.range = .today
        database.response = .success(nil)
        await provider.fetchAgain(in: database)
        #expect(provider.error == nil)
        #expect(provider.refreshError == nil)
        #expect(provider.tiles?.isEmpty == true)
        #expect(database.queries.count == 12)
    }

    @Test("A failed first load for another range preserves the previous range")
    func returnAfterRangeFailure() async {
        let database = MetricsReader()
        let provider = MetricsListProvider(now: { now })
        await provider.fetchAgain(in: database)

        provider.range = .year
        database.response = .failure(URLError(.timedOut))
        await provider.fetchAgain(in: database)
        #expect(provider.error != nil)
        #expect(provider.tiles == nil)

        provider.range = .today
        #expect(provider.tiles?.first?.value == 1)
        #expect(provider.error == nil)
        #expect(provider.refreshError == nil)
        #expect(database.queries.count == 6)
    }

    @Test("Different backend sessions have independent tiles and requests")
    func separateBackends() async {
        let first = MetricsReader()
        let second = MetricsReader()
        let a = MetricsListProvider(now: { now })
        let b = MetricsListProvider(now: { now })
        await a.fetchAgain(in: first)
        #expect(b.isLoading)

        second.response = .success(2)
        await b.fetchAgain(in: second)
        #expect(a.tiles?.first?.value == 1)
        #expect(b.tiles?.first?.value == 2)
        #expect(first.queries.count == 3)
        #expect(second.queries.count == 3)
    }
}

@MainActor
private final class MetricsReader: DatabaseReader {
    @MainActor
    final class Pause {
        let started = Gate()
        let finish = Gate()
        private let returned = Gate()
        private var cancellations: [Bool] = []

        func wait() async {
            await finish.wait()
            cancellations.append(Task.isCancelled)
            if cancellations.count == 3 {
                returned.open()
            }
        }

        func releaseCancelledReads() async {
            finish.open()
            await returned.wait()
            #expect(cancellations == [true, true, true])
        }
    }

    private(set) var queries: [MetricSeriesQuery] = []
    private var pending: Pause?
    var response: Result<Double?, Error> = .success(1)

    func pause() -> Pause {
        let pause = Pause()
        pending = pause
        return pause
    }

    func metricSeries(matching query: MetricSeriesQuery) async throws -> [MetricSeries] {
        queries.append(query)
        let response = response
        if let pending {
            if queries.count.isMultiple(of: 3) {
                self.pending = nil
                pending.started.open()
            }
            await pending.wait()
        }

        guard query.values == .int, let value = try response.get() else {
            return []
        }
        let point = MetricSeriesPoint(date: query.range.lowerBound, value: value)
        return [MetricSeries(name: "requests", category: "counter", points: [point])]
    }

    func activity(in range: Range<Date>) async throws -> [ActivityPoint] { [] }
    func retention(in range: Range<Date>) async throws -> [RetentionCohort] { [] }
    func devices(in range: Range<Date>) async throws -> [DeviceActivity] { [] }
    func incidentIndex(recordType: String, in range: Range<Date>) async throws -> IncidentIndex? { nil }
    func lookup(recordName: String, fields: [String]?) async throws -> Record { throw RecordNotFoundError() }
    func read(matching query: RecordQuery, fields: [String]?, limit: Int) async throws -> RecordChunk { RecordChunk(records: [], cursor: nil) }
    func eventSeries(matching query: EventSeriesQuery) async throws -> [MetricSeries] { [] }
    func lifecycleSeries(matching query: LifecycleSeriesQuery) async throws -> [MetricSeries] { [] }
}
