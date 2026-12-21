//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import CoreData
import CryptoKit
import Foundation
import Scout

extension CachingDatabase: DeviceReader {
    func deviceCountsByLastDay(in range: Range<Date>) async throws -> [Date: Int] {
        try await base.deviceCountsByLastDay(in: range)
    }

    func devices(in range: Range<Date>) async throws -> [DeviceActivity] {
        let lowerWeek = range.lowerBound.startOfWeek
        let frozenLower = lowerWeek == range.lowerBound ? lowerWeek : lowerWeek.addingWeek(1)
        let monday = now().addingDay(-1).startOfWeek.addingDay()
        let frozenUpper = min(range.upperBound, monday.addingWeek(-1))

        guard frozenLower < frozenUpper else {
            return try await base.devices(in: range)
        }

        let period = IncidentRange.allCases.first { range.lowerBound.addingDay($0.dayCount) == range.upperBound }
        async let head = deviceSlice(in: range.lowerBound..<frozenLower)
        async let tail = deviceSlice(in: frozenUpper..<range.upperBound)
        let frozen = try await frozenDevices(in: frozenLower..<frozenUpper, period: period)

        return try await [DeviceActivity](merging: [head, frozen, tail]).filter { $0.sessions > 0 }
    }

    private func deviceSlice(in range: Range<Date>) async throws -> [DeviceActivity] {
        guard !range.isEmpty else {
            return []
        }

        if let reader = base as? any DeviceSliceReader {
            return try await reader.deviceSlice(in: range)
        }
        return try await base.devices(in: range)
    }

    private func frozenDevices(in frozen: Range<Date>, period: IncidentRange?) async throws -> [DeviceActivity] {
        let fingerprint = [scope, "devices", period?.rawValue].compactMap { $0 }.joined(separator: "|")
        let span = await cache.deviceSpan(for: fingerprint, in: frozen)
        let checkedAt = now()
        let reuseHistory = base is any DeviceSliceReader
        if reuseHistory, let span, span.upper == frozen.upperBound, span.isFresh(at: checkedAt) {
            return span.records.compactMap(DeviceActivity.init(record:))
        }

        let history: DeviceHistory
        do {
            history = try await DeviceHistory(range: frozen, read: base.lifecycleSeries)
        } catch {
            try Task.checkCancellation()
            return try await deviceSlice(in: frozen)
        }

        let cached = try history.validated(span, from: frozen.lowerBound)
        let cachedUpper = cached?.upper ?? frozen.lowerBound
        let devices = cached?.records.compactMap(DeviceActivity.init(record:)) ?? []

        if cachedUpper == frozen.upperBound {
            if reuseHistory, let marker = cached?.deviceMarker {
                await cache.renew(marker, for: fingerprint, at: checkedAt)
            }

            return devices
        }

        let fetched = try await deviceSlice(in: cachedUpper..<frozen.upperBound)
        let merged = [DeviceActivity](merging: [devices, fetched])

        var marker = try history.marker(for: frozen)
        if reuseHistory {
            marker["checked_at"] = checkedAt
        }
        await cache.replace([marker] + merged.map(\.record), for: fingerprint, covering: frozen)
        return merged
    }
}

extension RecordCache {
    fileprivate func renew(_ marker: Record, for fingerprint: String, at date: Date) {
        guard let context, let start: Date = marker["date"] else {
            return
        }

        do {
            try context.performAndWait {
                let request = CachedRecord.request(fingerprint: fingerprint, in: start..<start.addingTimeInterval(1))
                for row in try context.fetch(request) where try JSONDecoder().decode(Record.self, from: row.payload) == marker {
                    var updated = marker
                    updated["checked_at"] = date
                    row.payload = try JSONEncoder().encode(updated)
                    row.size = Int64(row.payload.count)
                    try context.save()
                    return
                }
            }
        } catch {
            context.performAndWait { context.rollback() }
            print("Failed to refresh the device history timestamp: \(error)")
        }
    }

    fileprivate func deviceSpan(for fingerprint: String, in frozen: Range<Date>) -> CoveredSpan? {
        guard let covered = coveredRange(for: fingerprint) else {
            return nil
        }
        guard covered.lowerBound == frozen.lowerBound, covered.upperBound <= frozen.upperBound else {
            return nil
        }
        guard let records = records(for: fingerprint, in: covered) else {
            return nil
        }
        return CoveredSpan(records: records, upper: covered.upperBound)
    }
}

extension CoveredSpan {
    fileprivate func isFresh(at date: Date) -> Bool {
        guard let checked: Date = deviceMarker?["checked_at"] else {
            return false
        }
        return checked <= date && date < checked.addingDay()
    }

    fileprivate var deviceMarker: Record? {
        records.first { $0.recordType == "DeviceHistory" }
    }
}

extension DeviceHistory {
    fileprivate func validated(_ span: CoveredSpan?, from lower: Date) throws -> CoveredSpan? {
        guard let span, var stored = span.deviceMarker else {
            return nil
        }

        stored.fields["record_names"] = nil
        stored.fields["checked_at"] = nil
        let expected = try marker(for: lower..<span.upper)
        return stored == expected ? span : nil
    }

    fileprivate func marker(for range: Range<Date>) throws -> Record {
        let rows = series.compactMap { series -> [String]? in
            let points = series.points.prefix { $0.date < range.upperBound }
            guard !points.isEmpty else {
                return nil
            }

            let key = [series.name, series.category ?? "", series.version ?? ""]
            return key + points.map { "\($0.date.millisecondsSince1970):\($0.value)" }
        }

        var marker = Record(recordType: "DeviceHistory", recordID: "lifecycle")
        marker["date"] = range.lowerBound
        marker["upper"] = range.upperBound
        marker["digest"] = Data(SHA256.hash(data: try JSONEncoder().encode(rows)))
        return marker
    }
}

extension [DeviceActivity] {
    fileprivate init(merging parts: [[DeviceActivity]]) {
        var merged: [String: DeviceActivity] = [:]

        for activity in parts.joined() {
            guard let current = merged[activity.deviceID] else {
                merged[activity.deviceID] = activity
                continue
            }

            merged[activity.deviceID] = DeviceActivity(
                deviceID: activity.deviceID,
                model: activity.model ?? current.model,
                osVersion: activity.osVersion ?? current.osVersion,
                lastSeen: activity.sessions > 0 ? activity.lastSeen : current.lastSeen,
                sessions: current.sessions + activity.sessions,
                crashes: current.crashes + activity.crashes
            )
        }

        self = merged.values.sorted { $0.deviceID < $1.deviceID }
    }
}

extension DeviceActivity {
    fileprivate init?(record: Record) {
        let deviceID: String? = record["device_id"]
        let lastSeen: Date? = record["date"]
        let sessions: Int? = record["sessions"]
        let crashes: Int? = record["crashes"]

        guard let deviceID, let lastSeen, let sessions, let crashes else {
            return nil
        }

        self.init(
            deviceID: deviceID,
            model: record["model"],
            osVersion: record["os_version"],
            lastSeen: lastSeen,
            sessions: sessions,
            crashes: crashes
        )
    }

    fileprivate var record: Record {
        var record = Record(recordType: "DeviceActivity", recordID: UUID().uuidString)
        record["date"] = lastSeen
        record["device_id"] = deviceID
        record["model"] = model
        record["os_version"] = osVersion
        record["sessions"] = sessions
        record["crashes"] = crashes
        return record
    }
}
