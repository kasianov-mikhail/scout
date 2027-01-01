//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

struct TimelineFeed {
    let deviceID: UUID
    let database: RecordReader

    func device() async throws -> Device {
        let query = RecordQuery(
            recordType: Device.self,
            filters: [RecordQuery.Filter(field: "device_id", op: .equals, value: .string(deviceID.uuidString))]
        )
        if let record = try await database.read(matching: query, fields: Device.desiredKeys, limit: 1).records.first {
            return try Device(record: record)
        }
        return Device(
            date: nil,
            id: deviceID.uuidString,
            deviceID: deviceID
        )
    }

    func installs() async throws -> [Install] {
        let query = RecordQuery(
            recordType: Install.self,
            filters: [RecordQuery.Filter(field: "device_id", op: .equals, value: .string(deviceID.uuidString))]
        )
        return try await database.readAll(matching: query, fields: Install.desiredKeys)
    }

    func launches() async throws -> [Launch] {
        let query = RecordQuery(
            recordType: Launch.self,
            filters: [RecordQuery.Filter(field: "device_id", op: .equals, value: .string(deviceID.uuidString))]
        )
        return try await database.readAll(matching: query, fields: Launch.desiredKeys)
    }

    func rail() async throws -> Rail {
        async let device = self.device()
        async let installs = self.installs()
        async let launches = self.launches()
        return try await Rail(
            device: device,
            installs: installs,
            launches: launches
        )
    }

    func incidents() async throws -> TimelineIncidents {
        async let crashes: [Crash] = records(Crash.self)
        async let hangs: [Hang] = records(Hang.self)
        async let resources: [ResourceException] = records(ResourceException.self)

        return try await TimelineIncidents(
            crashes: crashes,
            hangs: hangs,
            resources: resources
        )
    }

    func anchor(for sessionID: UUID) async throws -> TimelineAnchor? {
        let query = RecordQuery(
            recordType: Session.self,
            filters: [RecordQuery.Filter(field: "session_id", op: .equals, value: .string(sessionID.uuidString))]
        )
        let page = try await database.read(
            matching: query,
            fields: ["start_date", "install_id"],
            limit: 1
        )
        guard let record = page.records.first, let date: Date = record["start_date"] else {
            return nil
        }
        return TimelineAnchor(date: date, installID: record["install_id"].flatMap(UUID.init))
    }

    func versions(installIDs: [UUID]) async throws -> [Version] {
        guard !installIDs.isEmpty else {
            return []
        }

        let records = try await database.readAll(
            type: Version.self,
            field: "install_id",
            values: installIDs.map(\.uuidString),
            fields: Version.desiredKeys
        )

        return try records.map { try Version(record: $0) }.sorted(byDate: \.date)
    }

    private func records<Element: RecordDecodable>(_ type: Element.Type) async throws -> [Element] {
        let query = RecordQuery(
            recordType: type,
            filters: [RecordQuery.Filter(field: "device_id", op: .equals, value: .string(deviceID.uuidString))],
            sort: [RecordQuery.Sort(field: "date", ascending: true)]
        )
        return try await database.readAll(matching: query, fields: Element.desiredKeys)
    }
}

struct TimelineIncidents {
    var crashes: [Crash] = []
    var hangs: [Hang] = []
    var resources: [ResourceException] = []
    var versions: [Version] = []
}

extension Array {
    func sorted(byDate keyPath: KeyPath<Element, Date?>) -> [Element] {
        sorted {
            ($0[keyPath: keyPath] ?? .distantPast) < ($1[keyPath: keyPath] ?? .distantPast)
        }
    }
}
