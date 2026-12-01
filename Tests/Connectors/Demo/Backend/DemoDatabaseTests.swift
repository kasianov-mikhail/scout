//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Testing

@testable import DemoConnector
@testable import Scout
@testable import ScoutUI

@Suite struct DemoDatabaseTests {
    static let now = Date()
    static let corpus = DemoCorpus.Corpus(now: now)

    let database = DemoDatabase(corpus: DemoDatabaseTests.corpus)
    let range = DemoDatabaseTests.now.trailingYear

    private func records(_ type: any RecordDecodable.Type) async throws -> [Record] {
        try await database.readAll(matching: RecordQuery(recordType: type), fields: nil)
    }

    @Test func rawRecordsPresentForEveryListType() async throws {
        #expect(try await !records(Device.self).isEmpty)
        #expect(try await !records(Install.self).isEmpty)
        #expect(try await !records(Launch.self).isEmpty)
        #expect(try await !records(Session.self).isEmpty)
        #expect(try await !records(Crash.self).isEmpty)
        #expect(try await !records(Hang.self).isEmpty)
        #expect(try await !records(Event.self).isEmpty)
    }

    @Test func incidentIndexMatchesTheGroupedRecords() async throws {
        let crashes = try await records(Crash.self).map(Crash.init(record:)).filter { $0.date.map(range.contains) == true }
        let hangs = try await records(Hang.self).map(Hang.init(record:)).filter { $0.date.map(range.contains) == true }

        let crashTallies = try #require(try await database.incidentIndex(recordType: Crash.recordType, in: range)).tallies
        let hangTallies = try #require(try await database.incidentIndex(recordType: Hang.recordType, in: range)).tallies

        #expect(Dictionary(crashTallies.map { ($0.fingerprint, $0.count) }) { $1 } == Dictionary(grouping: crashes, by: \.fingerprint).mapValues(\.count))
        #expect(Dictionary(hangTallies.map { ($0.fingerprint, $0.count) }) { $1 } == Dictionary(grouping: hangs, by: \.fingerprint).mapValues(\.count))
    }

    @Test func lifecycleSeriesPopulateWithAndWithoutVersions() async throws {
        for name in [SessionEntry.recordType, CrashEntry.recordType, HangEntry.recordType] {
            let byVersion = try await database.lifecycleSeries(
                matching: LifecycleSeriesQuery(name: name, bucket: .day, byVersion: true, range: range))
            #expect(!byVersion.isEmpty, "expected by-version \(name) series")
            #expect(byVersion.allSatisfy { $0.version != nil })

            let aggregate = try await database.lifecycleSeries(matching: LifecycleSeriesQuery(name: name, range: range))
            #expect(aggregate.count == 1, "expected one aggregate \(name) series")
            #expect(aggregate.allSatisfy { $0.version == nil })
        }
    }

    @Test func aggregateSeriesEqualsSumOfVersions() async throws {
        let byVersion = try await database.lifecycleSeries(
            matching: LifecycleSeriesQuery(name: SessionEntry.recordType, byVersion: true, range: range))
        let aggregate = try await database.lifecycleSeries(matching: LifecycleSeriesQuery(name: SessionEntry.recordType, range: range))

        #expect(byVersion.total == aggregate.total)
        #expect(try await aggregate.total == records(Session.self).count)
    }

    @Test func exitSeriesCoverEveryEndedSessionAndCrash() async throws {
        let exits = try await database.lifecycleSeries(matching: LifecycleSeriesQuery(name: ExitReason.metricName, byVersion: true, range: range))
        let endedSessions = try await records(Session.self).count { record in
            guard let end: Date = record["end_date"] else { return false }
            return end < Self.now && range.contains(end)
        }
        let crashes = try await database.lifecycleSeries(matching: LifecycleSeriesQuery(name: CrashEntry.recordType, range: range))

        #expect(exits.total == endedSessions + crashes.total)
        #expect(Set(exits.compactMap(\.category)).isSuperset(of: ["normal", "memory_pressure", "bad_access"]))
        #expect(exits.allSatisfy { $0.version != nil })
    }

    @Test func resourceSeriesSplitByKind() async throws {
        let resources = try await database.lifecycleSeries(
            matching: LifecycleSeriesQuery(name: ResourceEntry.recordType, byVersion: true, range: range)
        )

        #expect(Set(resources.compactMap(\.category)) == ["cpu", "disk_write"])
        #expect(resources.allSatisfy { $0.version != nil })
        #expect(try await resources.total == records(ResourceException.self).count)
    }

    @Test func screenSeriesSplitByScreen() async throws {
        let screens = try await database.lifecycleSeries(
            matching: LifecycleSeriesQuery(name: ScreenEntry.recordType, byVersion: true, range: range)
        )
        let records = database.records.filter { $0.recordType == ScreenEntry.recordType }

        #expect(Set(screens.compactMap(\.category)).isSubset(of: DemoNavigation.transitions.keys))
        #expect(screens.allSatisfy { $0.version != nil })
        #expect(screens.total == records.count)
    }

    @Test func conditionSeriesSplitByKind() async throws {
        let conditions = try await database.lifecycleSeries(
            matching: LifecycleSeriesQuery(name: ConditionEntry.recordType, byVersion: true, range: range)
        )
        let records = database.records.filter { $0.recordType == ConditionEntry.recordType }

        #expect(Set(conditions.compactMap(\.category)).isSubset(of: Condition.allCases.map(\.rawValue)))
        #expect(conditions.allSatisfy { $0.version != nil })
        #expect(conditions.total == records.count)
    }

    @Test func screensFollowEachOtherWithinASession() {
        let records = database.records.filter { $0.recordType == ScreenEntry.recordType }
        let sessions = Dictionary(grouping: records) { $0["session_id"] ?? "" }

        for screens in sessions.values {
            let ordered = screens.sorted { ($0["date"] ?? Date.distantPast) < ($1["date"] ?? Date.distantPast) }
            let names: [String?] = ordered.map { $0["category"] }
            let previous: [String?] = ordered.map { $0["previous"] }

            #expect(previous == [nil] + names.dropLast())
        }
    }

    @Test func launchSeriesCoverEverySession() async throws {
        let launches = try await database.lifecycleSeries(
            matching: LifecycleSeriesQuery(name: PerformanceMetric.launchTime.rawValue, byVersion: true, range: range)
        )
        let sessions = try await database.lifecycleSeries(matching: LifecycleSeriesQuery(name: SessionEntry.recordType, range: range))

        #expect(launches.total == sessions.total)
        #expect(launches.allSatisfy { $0.version != nil && $0.category != nil })
    }

    @Test func eventSeriesTotalsMatchEventRecords() async throws {
        for name in DemoEvents.names {
            let series = try await database.eventSeries(matching: EventSeriesQuery(name: name, range: range))
            let stored = try await database.readAll(
                matching: RecordQuery(
                    recordType: Event.self,
                    filters: [.init(field: "name", op: .equals, value: .string(name))]),
                fields: nil
            ).count

            #expect(series.total == stored, "\(name): series \(series.total) != \(stored) records")
        }
    }

    @Test func telemetryAndNetworkSeriesPopulate() async throws {
        #expect(try await !database.metricSeries(Int.self, category: "counter", in: range).isEmpty)
        #expect(
            try await !database.metricSeries(
                Int.self, categories: LatencyBuckets.categories + StatusBuckets.categories, in: range
            ).isEmpty)
        #expect(try await !database.metricSeries(Int.self, categories: RecorderBuckets.categories, in: range).isEmpty)
    }

    @Test func timerSeriesAreRecordedInSeconds() async throws {
        let series = try await database.metricSeries(
            Double.self, category: Telemetry.Export.timer.rawValue, in: range)

        #expect(!series.isEmpty)
        let values = series.flatMap(\.points).map(\.value)
        #expect(values.allSatisfy { $0 > 0 && $0 < 10 }, "timer values out of range: \(values.max() ?? 0)")
    }

    // The corpus seeds a fixed number of slots per day and clamps them to now,
    // so a day still in progress holds only the slots that have already
    // elapsed. Asking for today makes the multi-bucket expectation below depend
    // on the hour the suite happens to run at, and just after midnight UTC
    // there is a single bucket. The last full day always holds all of them.
    @Test func hourlyBucketsResolveWithinADay() async throws {
        let yesterday = Date().startOfDay.addingDay(-1)..<Date().startOfDay
        let series = try await database.metricSeries(
            matching: MetricSeriesQuery(
                name: DemoMetrics.counters[0],
                category: Telemetry.Export.counter.rawValue,
                bucket: .hour,
                range: yesterday
            ))

        #expect(series.count == 1)
        #expect(try #require(series.first).points.count > 1)
    }

    @Test func pagedReadsContinueThroughTheCursor() async throws {
        let query = RecordQuery(
            recordType: Session.self, sort: [.init(field: "start_date", ascending: false)])

        var chunk = try await database.read(matching: query, fields: nil, limit: 25)
        var pages = 1
        var total = chunk.records.count

        while let cursor = chunk.cursor {
            chunk = try await cursor.next(nil)
            total += chunk.records.count
            pages += 1
        }

        #expect(pages > 1)
        #expect(try await total == records(Session.self).count)
    }

    @Test func unlimitedReadReturnsNewestPageWithCursor() async throws {
        let chunk = try await database.read(matching: RecordQuery(recordType: Session.self), fields: nil)
        let starts: [Date] = chunk.records.compactMap { $0["start_date"] }

        #expect(chunk.records.count == defaultRecordPageSize)
        #expect(chunk.cursor != nil)
        #expect(starts == starts.sorted(by: >))
    }

    @Test func stringFieldsSortLexicographically() async throws {
        let query = RecordQuery(recordType: Session.self, sort: [.init(field: "app_version", ascending: true)])
        let versions = try await database.read(matching: query, fields: nil).records.compactMap { record -> String? in
            record["app_version"]
        }

        #expect(!versions.isEmpty)
        #expect(versions == versions.sorted())
    }

    @Test func lookupResolvesSeededRecords() async throws {
        let session = try await records(Session.self).first
        let record = try await database.lookup(recordName: try #require(session).recordID, fields: nil)
        #expect(record.fields["app_version"] != nil)
    }

    @Test func activityAndRetentionAggregate() async throws {
        #expect(try await !database.activity(in: range).isEmpty)
        #expect(try await !database.retention(in: range).isEmpty)
    }

    @Test func activityCountsDistinctDevices() async throws {
        let points = try await database.activity(in: range)

        #expect(points.map(\.mau).max() ?? 0 > 50)
        #expect(points.map(\.dau).max() ?? 0 > 5)
    }

    @Test func retentionMaturityFollowsCorpusNow() async throws {
        let pinned = DemoDatabase(corpus: DemoCorpus.Corpus(now: Date().addingTimeInterval(-200 * 86400)))
        let cohorts = try await pinned.retention(in: range)

        #expect(!cohorts.isEmpty)
        #expect(cohorts.contains { $0.retention.contains { $0 == nil } })
    }

    @Test func sessionsNeverStartBeforeTheirInstall() async throws {
        var installDates: [String: Date] = [:]
        for record in try await records(Install.self) {
            installDates[record["install_id"] ?? ""] = record["date"]
        }

        let early = try await records(Session.self).filter { record in
            guard let installID: String = record["install_id"], let start: Date = record["start_date"], let installed = installDates[installID] else {
                return false
            }
            return start < installed
        }

        #expect(early.isEmpty, "\(early.count) sessions start before their install")
    }

    @Test func hostWritesDoNotLeakIntoTheExhibit() async throws {
        let before = try await records(Event.self).count
        try await database.write(record: Record(recordType: EventEntry.recordType, recordID: UUID().uuidString))

        #expect(try await records(Event.self).count == before)
    }
}

extension [MetricSeries] {
    fileprivate var total: Int {
        flatMap(\.points).reduce(0) { $0 + Int($1.value) }
    }
}
