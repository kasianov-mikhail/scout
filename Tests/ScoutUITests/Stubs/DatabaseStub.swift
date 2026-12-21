//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import ConnectorSupport
import Foundation
import Scout

@testable import ScoutUI
@testable import Support

/// In-memory `DatabaseReader` for timeline tests.
///
/// Answers every query with the canned records of the query's record type
/// that match its filters, truncated to the requested limit (without a
/// continuation cursor). Reads can be suspended behind a `Gate` to freeze a
/// fetch mid-flight, and are counted per record type so tests can assert how
/// many queries a flow issued and what they asked for.
///
final class DatabaseStub: DatabaseReader, @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [String: [Record]] = [:]
    private var seriesStorage: [MetricSeries] = []
    private var indexes: [String: IncidentIndex] = [:]
    private var counts: [String: Int] = [:]
    private var lookupCounts: [String: Int] = [:]
    private var queries: [RecordQuery] = []
    private var seriesCalls = 0
    private var deviceCalls = 0

    /// When set, every read suspends until the gate opens.
    var gate: Gate?

    /// When set, every record read throws it.
    var failure: (any Error)?

    func add(_ records: Record...) {
        lock.lock()
        defer { lock.unlock() }
        for record in records {
            storage[record.recordType, default: []].append(record)
        }
    }

    func add(series: MetricSeries...) {
        lock.lock()
        defer { lock.unlock() }
        seriesStorage += series
    }

    func add(index: IncidentIndex, for recordType: String) {
        lock.lock()
        defer { lock.unlock() }
        indexes[recordType] = index
    }

    func readCount(of recordType: String) -> Int {
        lock.lock()
        defer { lock.unlock() }
        return counts[recordType] ?? 0
    }

    func queries(of recordType: String) -> [RecordQuery] {
        lock.lock()
        defer { lock.unlock() }
        return queries.filter { $0.recordType.recordType == recordType }
    }

    var seriesReadCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return seriesCalls
    }

    func lookupCount(for recordName: String) -> Int {
        lock.withLock { lookupCounts[recordName, default: 0] }
    }

    func lookup(recordName: String, fields: [String]?) async throws -> Record {
        try lock.withLock {
            lookupCounts[recordName, default: 0] += 1
            guard let record = storage.values.joined().first(where: { $0.recordID == recordName }) else {
                throw RecordNotFoundError()
            }
            return record
        }
    }

    func read(matching query: RecordQuery, fields: [String]?, limit: Int) async throws -> RecordChunk {
        await gate?.wait()
        if let failure {
            throw failure
        }
        return chunk(matching: query, limit: limit)
    }

    private func chunk(matching query: RecordQuery, limit: Int) -> RecordChunk {
        lock.lock()
        defer { lock.unlock() }
        counts[query.recordType.recordType, default: 0] += 1
        queries.append(query)

        return RecordChunk(page: (storage[query.recordType.recordType] ?? []).matching(query), limit: limit)
    }

    func eventSeries(matching query: EventSeriesQuery) async throws -> [MetricSeries] {
        await gate?.wait()
        return seriesChunk(kind: .event, name: query.name, category: nil, byVersion: false, range: query.range)
    }

    func lifecycleSeries(matching query: LifecycleSeriesQuery) async throws -> [MetricSeries] {
        await gate?.wait()
        return seriesChunk(kind: .lifecycle, name: query.name, category: nil, byVersion: query.byVersion, range: query.range)
    }

    func metricSeries(matching query: MetricSeriesQuery) async throws -> [MetricSeries] {
        await gate?.wait()
        return seriesChunk(kind: .metric, name: query.name, category: query.category, byVersion: false, range: query.range)
    }

    private func seriesChunk(kind: SeriesKind, name: String?, category: String?, byVersion: Bool, range: Range<Date>) -> [MetricSeries] {
        lock.lock()
        defer { lock.unlock() }
        seriesCalls += 1

        return
            seriesStorage
            .filter { SeriesKind(series: $0) == kind }
            .filter { name == nil || $0.name == name }
            .filter { category == nil || $0.category == category }
            .filter { !byVersion || $0.version != nil }
            .compactMap { series in
                let points = series.points.filter { range.contains($0.date) }
                guard !points.isEmpty else { return nil }
                return MetricSeries(
                    name: series.name, category: series.category, version: series.version, points: points)
            }
    }

    func activity(in range: Range<Date>) async throws -> [ActivityPoint] {
        []
    }

    func retention(in range: Range<Date>) async throws -> [RetentionCohort] {
        []
    }

    var deviceReadCount: Int {
        lock.withLock { deviceCalls }
    }

    func devices(in range: Range<Date>) async throws -> [DeviceActivity] {
        lock.withLock { deviceCalls += 1 }

        return [DeviceActivity](
            devices: stored(Device.recordType),
            sessions: stored(Session.recordType).filter { record in
                (record["start_date"] as Date?).map(range.contains) ?? false
            },
            crashes: stored(Crash.recordType).filter { record in
                (record["date"] as Date?).map(range.contains) ?? false
            }
        )
    }

    func incidentIndex(recordType: String, in range: Range<Date>) async throws -> IncidentIndex? {
        storedIndex(recordType)
    }

    private func storedIndex(_ type: String) -> IncidentIndex? {
        lock.lock()
        defer { lock.unlock() }
        return indexes[type]
    }

    private func stored(_ type: String) -> [Record] {
        lock.lock()
        defer { lock.unlock() }
        return storage[type] ?? []
    }
}

/// A reusable async latch: `wait()` suspends until `open()` is called; once
/// open, it never blocks again.
///
final class Gate: @unchecked Sendable {
    private let lock = NSLock()
    private var isOpen = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func open() {
        lock.lock()
        isOpen = true
        let parked = waiters
        waiters = []
        lock.unlock()
        parked.forEach { $0.resume() }
    }

    func wait() async {
        await withCheckedContinuation { continuation in
            lock.lock()
            if isOpen {
                lock.unlock()
                continuation.resume()
            } else {
                waiters.append(continuation)
                lock.unlock()
            }
        }
    }
}

extension Record {
    static func deviceStub(deviceID: UUID, date: Date, model: String? = nil) -> Record {
        var record = Device(
            date: date,
            id: deviceID.uuidString,
            deviceID: deviceID
        ).record
        record["model"] = model
        return record
    }

    static func installStub(installID: UUID, deviceID: UUID, date: Date) -> Record {
        Install(
            date: date,
            id: installID.uuidString,
            installID: installID,
            deviceID: deviceID
        ).record
    }

    static func launchStub(launchID: UUID, installID: UUID, deviceID: UUID, startDate: Date) -> Record {
        var record = Launch(
            startDate: startDate,
            endDate: nil,
            id: launchID.uuidString,
            launchID: launchID,
            installID: installID
        ).record
        record["device_id"] = deviceID.uuidString
        return record
    }

    static func sessionStub(sessionID: UUID, launchID: UUID, installID: UUID, startDate: Date, endDate: Date? = nil, osVersion: String? = nil, appVersion: String? = nil, deviceID: UUID? = nil) -> Record {
        var record = Session(
            startDate: startDate,
            endDate: endDate,
            id: sessionID.uuidString,
            sessionID: sessionID,
            launchID: launchID,
            installID: installID
        ).record
        record["os_version"] = osVersion
        record["app_version"] = appVersion
        record["device_id"] = deviceID?.uuidString
        return record
    }

    static func crashStub(crashID: UUID = UUID(), deviceID: UUID, date: Date) -> Record {
        Crash(
            name: "Stub",
            fingerprint: "stub",
            reason: nil,
            stackTrace: [],
            date: date,
            source: .inProcess,
            id: crashID.uuidString,
            deviceID: deviceID,
            installID: nil,
            launchID: nil,
            sessionID: nil
        ).record
    }

    static func hangStub(hangID: UUID = UUID(), deviceID: UUID, date: Date, duration: TimeInterval = 1) -> Record {
        Hang(
            name: "Stub",
            fingerprint: "stub",
            reason: nil,
            stackTrace: [],
            duration: duration,
            date: date,
            id: hangID.uuidString,
            deviceID: deviceID,
            installID: nil,
            launchID: nil,
            sessionID: nil
        ).record
    }

    static func eventStub(name: String, sessionID: UUID, date: Date) -> Record {
        Event.stub(name: name, sessionID: sessionID, date: date).record
    }
}

private enum SeriesKind {
    case event, lifecycle, metric

    init(series: MetricSeries) {
        if series.category != nil {
            self = .metric
        } else if [Session.recordType, Crash.recordType, Hang.recordType, Version.recordType, Version.installMarker, Version.crashMarker].contains(series.name) {
            self = .lifecycle
        } else {
            self = .event
        }
    }
}
