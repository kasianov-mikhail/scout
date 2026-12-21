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

struct CachingDatabaseDevicesTests {
    let now = Date(timeIntervalSince1970: 60_000_000)
    let active = UUID().uuidString
    let quiet = UUID().uuidString
    let lapsed = UUID().uuidString

    var later: Date {
        now.addingWeek(1)
    }

    var range: Range<Date> {
        now.trailingYear
    }

    var frozenLower: Date {
        range.lowerBound.startOfWeek.addingWeek(1)
    }

    var frozenUpper: Date {
        now.startOfWeek.addingWeek(-1).addingDay()
    }

    func makeBase() -> SpyDatabase {
        let base = SpyDatabase()
        base.deviceSessions = [
            makeSession(device: active, date: range.lowerBound.addingTimeInterval(.day), system: "iOS 16.7"),
            makeSession(device: active, date: frozenLower.addingWeek(10), system: "iOS 17.4"),
            makeSession(device: active, date: frozenUpper.addingTimeInterval(2 * .day), system: "iOS 18.0"),
            makeSession(device: quiet, date: frozenLower.addingWeek(20), system: "iOS 17.2"),
            makeSession(device: lapsed, date: frozenLower.addingTimeInterval(.day), system: "iOS 15.8"),
            makeSession(device: lapsed, date: frozenLower.addingWeek(30), system: "iOS 16.1"),
        ]
        base.deviceCrashes = [
            makeCrash(device: active, date: frozenLower.addingWeek(10)),
            makeCrash(device: lapsed, date: frozenLower.addingTimeInterval(.day)),
        ]
        base.deviceRecords = [
            makeDevice(id: active, model: "iPhone15,3"),
            makeDevice(id: quiet, model: "iPad13,1"),
        ]
        return base
    }

    @Test("Last seen includes late sessions as the window slides")
    func latestSessions() async throws {
        let base = SpyDatabase()
        let database = CachingDatabase(base: base, scope: "test", cache: try makeRecordCache(), now: { now }, types: [])
        let start = now.startOfDay.addingDay(-29)
        let end = now.startOfDay.addingDay()
        let recent = now.startOfDay

        base.deviceSessions = [
            makeSession(device: active, date: start, system: "17"),
            makeSession(device: active, date: recent, system: "18"),
            makeSession(device: quiet, date: start.addingDay(), system: "17"),
            makeSession(device: lapsed, date: start, system: "17"),
        ]

        let first = try await database.lastSeenByDevice(in: start..<end)
        #expect(first == [active: recent, quiet: start.addingDay(), lapsed: start])
        #expect(base.deviceRanges == [start..<end])
        base.deviceSessions.append(makeSession(device: lapsed, date: start.addingDay(2), system: "17"))
        base.resetDeviceRanges()

        let next = try await database.lastSeenByDevice(in: start.addingDay()..<end.addingDay())
        #expect(next == [active: recent, quiet: start.addingDay(), lapsed: start.addingDay(2)])
        #expect(base.deviceRanges == [start.addingDay()..<end.addingDay()])
    }

    @Test("A repeated device request reads frozen weeks from the cache and fetches only the live edges")
    func devicesFetchesEdgesOnly() async throws {
        let base = makeBase()
        let database = CachingDatabase(base: base, scope: "test", cache: try makeRecordCache(), now: { now }, types: [])
        let uncached = try await base.devices(in: range)
        base.resetDeviceRanges()

        let first = try await database.devices(in: range)
        let coldRanges = base.deviceRanges
        base.resetDeviceRanges()
        let second = try await database.devices(in: range)

        #expect(Dictionary(uniqueKeysWithValues: uncached.map { ($0.deviceID, $0.sessions) }) == [active: 3, quiet: 1, lapsed: 2])
        #expect(first == uncached)
        #expect(second == uncached)
        #expect(Set(coldRanges) == [range.lowerBound..<frozenLower, frozenLower..<frozenUpper, frozenUpper..<range.upperBound])
        #expect(Set(base.deviceRanges) == [range.lowerBound..<frozenLower, frozenUpper..<range.upperBound])
    }

    @Test("Returning to Year refreshes both edges and keeps each backend's history separate")
    func devicesRefreshesEdgesAfterSwitch() async throws {
        let base = makeBase()
        let cache = try makeRecordCache()
        let database = CachingDatabase(base: base, scope: "test", cache: cache, now: { now }, types: [])
        let empty = SpyDatabase()
        let other = CachingDatabase(base: empty, scope: "other", cache: cache, now: { now }, types: [])

        let year = IncidentRange.year.range(now: now)
        let month = IncidentRange.month.range(now: now)
        let firstWeek = year.lowerBound.startOfWeek.addingWeek(1)
        let edges = [year.lowerBound..<firstWeek, frozenUpper..<year.upperBound]

        for period in [year, month] {
            _ = try await database.devices(in: period)
            #expect(try await other.devices(in: period).isEmpty)
        }

        base.deviceSessions.append(makeSession(device: active, date: year.lowerBound, system: "iOS 15.0"))
        base.deviceSessions.append(makeSession(device: active, date: now, system: "iOS 18.1"))
        base.deviceCrashes.append(makeCrash(device: active, date: now))
        let expected = try await base.devices(in: year)
        base.resetDeviceRanges()
        empty.resetDeviceRanges()

        #expect(try await database.devices(in: year) == expected)
        #expect(try await other.devices(in: year).isEmpty)
        #expect(base.deviceRanges.sorted { $0.lowerBound < $1.lowerBound } == edges)
        #expect(empty.deviceRanges.sorted { $0.lowerBound < $1.lowerBound } == edges)
    }

    @Test("A week sliding out of the range rebuilds the frozen weeks without it")
    func devicesDropsSlidWeek() async throws {
        let base = makeBase()
        let cache = try makeRecordCache()
        let database = CachingDatabase(base: base, scope: "test", cache: cache, now: { now }, types: [])
        let slid = CachingDatabase(base: base, scope: "test", cache: cache, now: { later }, types: [])
        let slidRange = later.trailingYear
        let uncached = try await base.devices(in: slidRange)

        _ = try await database.devices(in: range)
        base.resetDeviceRanges()
        let devices = try await slid.devices(in: slidRange)

        #expect(devices == uncached)
        #expect(devices.first { $0.deviceID == lapsed }?.crashes == 0)
        #expect(devices.first { $0.deviceID == lapsed }?.sessions == 1)
        #expect(base.deviceRanges.contains(slidRange.lowerBound.startOfWeek.addingWeek(1)..<frozenUpper.addingWeek()))
    }

    @Test("A snapshot extending past the requested upper bound cannot be trimmed by last seen")
    func devicesRejectsLongerSnapshot() async throws {
        let base = makeBase()
        let database = CachingDatabase(base: base, scope: "test", cache: try makeRecordCache(), now: { now }, types: [])
        let shorter = frozenLower..<frozenLower.addingWeek(20)
        let expected = try await base.devices(in: shorter)

        _ = try await database.devices(in: range)
        base.resetDeviceRanges()
        let devices = try await database.devices(in: shorter)

        #expect(devices == expected)
        #expect(base.deviceRanges == [shorter])
    }

    @Test("A newly frozen week is fetched alone and folded into the cache")
    func devicesExtendsFrozenWeeks() async throws {
        let base = makeBase()
        let cache = try makeRecordCache()
        let database = CachingDatabase(base: base, scope: "test", cache: cache, now: { now }, types: [])
        let extended = CachingDatabase(base: base, scope: "test", cache: cache, now: { later }, types: [])
        let wide = range.lowerBound..<later.startOfDay.addingDay()
        let uncached = try await base.devices(in: wide)
        base.series = [
            MetricSeries(name: Session.recordType, category: nil, points: [MetricSeriesPoint(date: frozenUpper, value: 1)])
        ]

        _ = try await database.devices(in: wide)
        base.resetDeviceRanges()
        let devices = try await extended.devices(in: wide)

        #expect(devices == uncached)
        #expect(Set(base.deviceRanges) == [range.lowerBound..<frozenLower, frozenUpper..<frozenUpper.addingWeek(1), frozenUpper.addingWeek(1)..<wide.upperBound])
    }

    @Test("The live tail moves on Monday at midnight UTC")
    func devicesWeekBoundary() async throws {
        let base = makeBase()
        let cache = try makeRecordCache()
        let monday = now.startOfWeek.addingDay()
        let start = monday.addingWeek(-3).startOfWeek
        let end = monday.addingDay()

        for date in [monday.addingTimeInterval(-1), monday] {
            let database = CachingDatabase(base: base, scope: "test", cache: cache, now: { date }, types: [])
            _ = try await database.devices(in: start..<end)
            base.resetDeviceRanges()
            _ = try await database.devices(in: start..<end)

            let upper = monday.addingWeek(date == monday ? -1 : -2)
            #expect(base.deviceRanges == [upper..<end])
        }
    }

    @Test("A snapshot without a lifecycle marker or with a changed hour is rebuilt")
    func devicesValidatesHistory() async throws {
        let base = makeBase()
        let cache = try makeRecordCache()
        let database = CachingDatabase(base: base, scope: "test", cache: cache, now: { now }, types: [])
        let frozen = frozenLower..<frozenUpper
        let expected = try await base.devices(in: frozen)
        await cache.replace([], for: "test|devices", covering: frozen)

        for date in [frozenLower, frozenLower.addingTimeInterval(3600)] {
            base.series = [MetricSeries(name: Session.recordType, category: nil, points: [MetricSeriesPoint(date: date, value: 1)])]
            base.resetDeviceRanges()
            #expect(try await database.devices(in: frozen) == expected)
            #expect(try await database.devices(in: frozen) == expected)
            #expect(base.deviceRanges == [frozen])
        }
    }

    private func makeSession(device: String, date: Date, system: String) -> Record {
        var record = Record(recordType: Session.recordType, recordID: UUID().uuidString)
        record["device_id"] = device
        record["start_date"] = date
        record["os_version"] = system
        return record
    }

    private func makeCrash(device: String, date: Date) -> Record {
        var record = Record(recordType: Crash.recordType, recordID: UUID().uuidString)
        record["device_id"] = device
        record["date"] = date
        return record
    }

    private func makeDevice(id: String, model: String) -> Record {
        var record = Record(recordType: "Device", recordID: UUID().uuidString)
        record["device_id"] = id
        record["model"] = model
        return record
    }
}
