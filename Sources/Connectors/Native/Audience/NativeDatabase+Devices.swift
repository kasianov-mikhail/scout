//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import ScoutDB

extension NativeDatabase: DeviceReader, DeviceSliceReader {
    func deviceCountsByLastDay(in range: Range<Date>) async throws -> [Date: Int] {
        let store = try await resolve()
        let gaps = try await store.query(VisitGapEntry.recordType).series(metric: .sum, group: "gap", range: range)
        var counts: [Date: Int] = [:]

        for point in gaps {
            let day = point.date.startOfDay
            let visits = Int(point.value)
            counts[day, default: 0] += visits

            // Each return replaces the previous visit. The capped gap is outside Home’s 30 days.
            guard let gap = Int(point.group), gap > 0, gap < VisitGapEntry.cap else {
                continue
            }
            let previous = day.addingDay(-gap)
            if previous >= range.lowerBound {
                counts[previous, default: 0] -= visits
            }
        }

        // A return can arrive before the visit it replaces.
        return counts.filter { $0.value > 0 }
    }

    func devices(in range: Range<Date>) async throws -> [DeviceActivity] {
        try await deviceFold(in: range).activities
    }

    func deviceSlice(in range: Range<Date>) async throws -> [DeviceActivity] {
        try await deviceFold(in: range).slice
    }

    private func deviceFold(in range: Range<Date>) async throws -> DeviceFold {
        let storage = try await resolveStorage()

        async let systems = deviceSystems(in: range, storage: storage)
        async let crashes = deviceCrashes(in: range, store: storage.store)

        let sessions = try await deviceSessions(in: range, store: storage.store)
        let models = try await deviceModels(for: sessions, store: storage.store)

        return try await DeviceFold(
            sessions: sessions,
            systems: systems,
            crashes: crashes,
            models: models
        )
    }

    private func deviceSystems(in range: Range<Date>, storage: Storage) async throws -> [SeriesPoint] {
        let entity = SessionEntry.recordType
        let group = CatalogEntry.deviceSystem
        let schema = try await storage.registry.schema(for: entity)

        guard schema.aggregates.contains(where: { $0.group == group && $0.field == nil && $0.bounds == nil }) else {
            return []
        }

        return try await storage.store.query(entity).series(
            metric: .sum,
            group: group,
            range: range
        )
    }

    private func deviceCrashes(in range: Range<Date>, store: EntityStore) async throws -> [SeriesPoint] {
        try await store.query(CrashEntry.recordType).series(
            metric: .sum,
            group: "device_id",
            range: range
        )
    }

    private func deviceSessions(in range: Range<Date>, store: EntityStore) async throws -> [SeriesPoint] {
        try await store.query(SessionEntry.recordType).series(
            metric: .sum,
            group: "device_id",
            range: range
        )
    }

    func deviceModels(for sessions: [SeriesPoint], store: EntityStore) async throws -> [String: String] {
        let devices = Set(sessions.lazy.filter(\.hasGroup).map(\.group))
        return try await deviceModelCache.models(for: devices) { missing in
            try await store.fetch(entity: DeviceEntry.recordType, uuids: missing)
        }
    }
}
