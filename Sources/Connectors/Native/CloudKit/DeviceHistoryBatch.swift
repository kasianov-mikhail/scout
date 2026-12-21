//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import CloudKit
import Foundation
import Scout
import ScoutDB

extension NativeDatabase {
    func deviceHistory(in range: Range<Date>, prefetching recordNames: [String]) async throws -> DeviceHistory {
        let storage = try await resolveStorage()
        guard let cloud = storage.cloud else {
            return try await DeviceHistory(range: range, read: lifecycleSeries)
        }

        let batch = try await DeviceHistoryBatch(database: cloud, recordNames: recordNames)
        let store = EntityStore(database: batch, registry: storage.registry)
        let flights = SeriesFlights()

        var history = try await DeviceHistory(range: range) { query in
            try await NativeLifecycleScanner(query: query, store: store, flights: flights).series
        }
        history.recordNames = await batch.recordNames
        return history
    }
}

private actor DeviceHistoryBatch: CloudDatabase {
    private let database: any CloudDatabase
    private let prefetched: Set<CKRecord.ID>
    private var recordsByID: [CKRecord.ID: CKRecord] = [:]
    private var requested: Set<CKRecord.ID> = []

    var recordNames: [String] {
        requested.map(\.recordName).sorted()
    }

    init(database: any CloudDatabase, recordNames: [String]) async throws {
        self.database = database
        self.prefetched = Set(recordNames.map(CKRecord.ID.init(recordName:)))

        let ids = Array(prefetched)
        try await withThrowingTaskGroup(of: Void.self) { group in
            for start in stride(from: 0, to: ids.count, by: defaultRecordPageSize) {
                let batch = Array(ids[start...].prefix(defaultRecordPageSize))
                group.addTask { try await self.load(batch) }
            }

            try await group.waitForAll()
        }
    }

    private func load(_ ids: [CKRecord.ID]) async throws {
        for record in try await database.fetchRecords(ids: ids) {
            recordsByID[record.recordID] = record
        }
    }

    func fetchRecord(id: CKRecord.ID) async throws -> CKRecord? {
        requested.insert(id)
        guard prefetched.contains(id) else {
            return try await database.fetchRecord(id: id)
        }
        return recordsByID[id]
    }

    func fetchRecords(ids: [CKRecord.ID]) async throws -> [CKRecord] {
        requested.formUnion(ids)
        guard !prefetched.isEmpty else {
            return try await database.fetchRecords(ids: ids)
        }

        let missing = ids.filter { !prefetched.contains($0) }
        if !missing.isEmpty {
            try await load(missing)
        }
        return ids.compactMap { recordsByID[$0] }
    }

    func records(matching query: CKQuery, desiredKeys: [String]?, resultsLimit: Int) async throws -> QueryPage {
        try await database.records(matching: query, desiredKeys: desiredKeys, resultsLimit: resultsLimit)
    }

    func records(continuingMatchFrom cursor: QueryCursor, desiredKeys: [String]?, resultsLimit: Int) async throws -> QueryPage {
        try await database.records(continuingMatchFrom: cursor, desiredKeys: desiredKeys, resultsLimit: resultsLimit)
    }

    func modifyRecords(saving: [CKRecord], deleting: [CKRecord.ID]) async throws {
        try await database.modifyRecords(saving: saving, deleting: deleting)
    }

    func saveIfUnchanged(_ records: [CKRecord]) async throws -> [(CKRecord.ID, Result<CKRecord, any Error>)] {
        try await database.saveIfUnchanged(records)
    }
}
