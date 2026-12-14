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

@testable import DemoConnector
@testable import NativeConnector

@Suite struct DemoGeneratorTests {
    private let origin = Date(timeIntervalSince1970: 1_767_139_200)

    @Test func partitionsAndLayers() throws {
        let end = origin.addingDay(9)
        let split = origin.addingDay(5).addingTimeInterval(13 * 3600 + 310)
        let whole = generateDemoRecords(in: origin..<end, layer: 1, startingAt: origin)
        let before = generateDemoRecords(in: origin..<split, layer: 1, startingAt: origin)
        let after = generateDemoRecords(in: split..<end, layer: 1, startingAt: origin)
        let next = generateDemoRecords(in: origin..<end, layer: 2, startingAt: origin)

        let ids = Set(whole.map(\.recordID))
        #expect(ids.count == whole.count)
        #expect(ids.isDisjoint(with: next.map(\.recordID)))
        #expect(whole.sorted { $0.recordID < $1.recordID } == (before + after).sorted { $0.recordID < $1.recordID })
        #expect(whole.allSatisfy { $0.demoDate.map((origin..<end).contains) == true })

        let devices = Set(whole.filter { $0.recordType == Device.recordType }.map(\.recordID))
        let installs = Set(whole.filter { $0.recordType == Install.recordType }.map(\.recordID))
        let launches = Set(whole.filter { $0.recordType == Launch.recordType }.map(\.recordID))
        let sessions = Set(whole.filter { $0.recordType == Session.recordType }.map(\.recordID))
        for record in whole {
            if let device: String = record["device_id"] { #expect(devices.contains(device)) }
            if let install: String = record["install_id"] { #expect(installs.contains(install)) }
            if let launch: String = record["launch_id"] { #expect(launches.contains(launch)) }
            if let session: String = record["session_id"] { #expect(sessions.contains(session)) }
        }
    }

    @Test func selectedStoriesProduceDistinctRecentRecords() throws {
        let end = origin.addingDay(9)
        let yesterday = end.addingDay(-1)
        let range = origin..<end

        let calm = generateDemoRecords(in: range, layer: 1, startingAt: origin, story: .calmDay)
        let recent = end.addingDay(-7)..<end
        #expect(!calm.contains { $0.recordType == Crash.recordType && $0.demoDate.map(recent.contains) == true })

        let release = generateDemoRecords(in: range, layer: 1, startingAt: origin, story: .badRelease)
        let crash = try #require(
            release.first { record in
                record.recordType == Crash.recordType && record.demoDate.map((yesterday..<end).contains) == true
            })
        #expect(try Crash(record: crash).stackTrace.contains { $0.contains("CheckoutViewModel") })

        let outage = generateDemoRecords(in: range, layer: 1, startingAt: origin, story: .outage)
        let normalIDs = Set(generateDemoRecords(in: range, layer: 1, startingAt: origin).map(\.recordID))
        let failures = outage.filter { !normalIDs.contains($0.recordID) && ($0["category"] as String?) == "status_5xx" }
        let start = yesterday.addingTimeInterval(14 * 3600 + 40 * 60)
        let slots = Set(stride(from: 0, to: 40 * 60, by: 10 * 60).map { start.addingTimeInterval(Double($0)) })
        #expect(Set(failures.compactMap(\.demoDate)) == slots)
        #expect(failures.count == slots.count * DemoMetrics.endpoints.count)
    }

    @Test func yearlyEventChartUsesAggregates() async throws {
        let range = origin..<origin.addingYear()
        let events = generateDemoRecords(in: range, layer: 1, startingAt: origin)
            .filter { $0.recordType == EventEntry.recordType }
        let cloud = InMemoryDatabase()
        let native = try await makeNative(cloud: cloud, records: events)

        cloud.resetRequests()
        let series = try await native.eventSeries(matching: EventSeriesQuery(bucket: .day, range: range))
        let points = series.flatMap(\.points)
        #expect(points.reduce(0) { $0 + Int($1.value) } == events.count)
        #expect(Set(points.map(\.date)).count == Int(range.upperBound.timeIntervalSince(range.lowerBound) / .day))
        #expect(cloud.requests[.query] == 0)
        #expect(cloud.requests[.continuation] == 0)
        #expect(cloud.requests.records < events.count)
    }

    @Test func nativeAcceptsAndAggregatesTheSameRecords() async throws {
        let now = Date()
        let range = now.startOfDay.addingDay(-38)..<now.startOfDay
        let records = generateDemoRecords(in: range, layer: 1, startingAt: range.lowerBound)
        let offline = DemoDatabase(records: records, in: range, now: now)
        let cloud = InMemoryDatabase()
        let native = try await makeNative(cloud: cloud, records: records)

        let events = EventSeriesQuery(name: DemoEvents.names[0], bucket: .day, range: range)
        let sessions = LifecycleSeriesQuery(name: SessionEntry.recordType, bucket: .day, byVersion: true, range: range)
        let firstSeen = LifecycleSeriesQuery(name: Version.installMarker, bucket: .day, byVersion: true, range: range)
        let network = MetricSeriesQuery(name: DemoMetrics.endpoints[0], category: StatusBuckets.categories[0], values: .int, bucket: .hour, range: range)

        #expect(try await values(native.eventSeries(matching: events)) == values(offline.eventSeries(matching: events)))
        #expect(try await values(native.lifecycleSeries(matching: sessions)) == values(offline.lifecycleSeries(matching: sessions)))
        #expect(try await values(native.lifecycleSeries(matching: firstSeen)) == values(offline.lifecycleSeries(matching: firstSeen)))
        #expect(try await values(native.metricSeries(matching: network)) == values(offline.metricSeries(matching: network)))

        let nativeActivity = try await native.activity(in: range)
        let offlineActivity = try await offline.activity(in: range)
        #expect(nativeActivity.map(\.dau) == offlineActivity.map(\.dau))
        #expect(nativeActivity.map(\.mau) == offlineActivity.map(\.mau))

        let nativeRetention = try await native.retention(in: range)
        let offlineRetention = try await offline.retention(in: range)
        #expect(nativeRetention.map(\.size) == offlineRetention.map(\.size))
        #expect(nativeRetention.map(\.retention) == offlineRetention.map(\.retention))

        let baseline = try await measureDevices(in: range, native: native, cloud: cloud)
        let added = generateDemoRecords(in: range, layer: 2, startingAt: range.lowerBound).filter {
            [Device.recordType, Session.recordType, Crash.recordType].contains($0.recordType)
        }
        try await native.write(records: added)
        let denser = try await measureDevices(in: range, native: native, cloud: cloud)
        #expect(!baseline.devices.isEmpty)
        let addedDevices = added.filter { $0.recordType == Session.recordType }.compactMap { $0["device_id"] as String? }
        #expect(Set(denser.devices) == Set(baseline.devices + addedDevices))
        #expect(denser.recordsRead > baseline.recordsRead)
    }

    private func makeNative(cloud: InMemoryDatabase, records: [Record]) async throws -> NativeDatabase {
        let registry = SchemaRegistry(database: cloud)
        let store = EntityStore(database: cloud, registry: registry)
        try await CatalogEntry.publishAll(into: store, registry: registry)
        let database = NativeDatabase { .init(store: store, registry: registry) }
        try await database.write(records: records)
        return database
    }

    private func measureDevices(in range: Range<Date>, native: NativeDatabase, cloud: InMemoryDatabase) async throws -> (devices: [String], recordsRead: Int) {
        cloud.resetRequests()
        let clock = ContinuousClock()
        let start = clock.now
        let devices = try await native.devices(in: range)
        let requests = cloud.requests
        print("Native Devices (in memory): \(devices.count) devices, \(requests.records) records, \(requests.total) requests, \(clock.now - start)")
        return (devices.map(\.deviceID), requests.records)
    }
}

private func values(_ series: [MetricSeries]) -> [String: [Date: Double]] {
    Dictionary(
        uniqueKeysWithValues: series.map { series in
            let key = [series.name, series.category ?? "", series.version ?? ""].joined(separator: "|")
            return (key, Dictionary(uniqueKeysWithValues: series.points.map { ($0.date, $0.value) }))
        })
}
