//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import ScoutDB
import ScoutDBTesting
import Testing

@testable import NativeConnector
@testable import Scout
@testable import Support

@Suite("Native device models")
struct NativeDeviceModelTests {
    private let cloud = ScoutDBTesting.InMemoryDatabase()
    private let database: NativeDatabase

    init() async throws {
        let registry = SchemaRegistry(database: cloud)
        let store = EntityStore(database: cloud, registry: registry)
        try await CatalogEntry.device.publish(into: store, registry: registry)
        database = NativeDatabase { .init(store: store, registry: registry) }
    }

    @Test("Repeated and overlapping sessions fetch only new device batches")
    func batches() async throws {
        let ids = (0..<322).map { _ in UUID().uuidString }
        let first = Array(ids.prefix(205))
        let overlapping = Array(ids.suffix(205))
        try await database.write(records: ids.map { makeDeviceRecord(id: $0, model: "model-\($0)") })

        try await checkModels([], requests: 0, records: 0)
        try await checkModels(first + first + [""], requests: 3, records: 205)
        try await checkModels(first, requests: 0, records: 0)
        try await checkModels(overlapping, requests: 2, records: 117)
        try await checkModels(ids, requests: 0, records: 0)
    }

    @Test("Missing records and absent models are retried alongside cached devices")
    func lateModels() async throws {
        var incomplete = makeDeviceRecord(id: "b", model: "iPad14,1")
        incomplete.fields["model"] = nil
        let empty = makeDeviceRecord(id: "d", model: "")
        try await database.write(records: [makeDeviceRecord(id: "a", model: "iPhone16,1"), incomplete, empty])
        let ids = ["a", "b", "c", "d"]
        #expect(try await database.models(for: ids) == ["a": "iPhone16,1"])

        try await database.write(records: [
            makeDeviceRecord(id: "b", model: "iPad14,1"),
            makeDeviceRecord(id: "c", model: "iPhone14,5"),
            makeDeviceRecord(id: "d", model: "iPhone15,2"),
        ])

        cloud.resetRequests()
        #expect(try await database.models(for: ids) == ["a": "iPhone16,1", "b": "iPad14,1", "c": "iPhone14,5", "d": "iPhone15,2"])
        #expect(cloud.requests[.fetch] == 1)
        #expect(cloud.requests.records == 3)
    }

    @Test("A failed read leaves cached models intact and the remaining IDs retryable")
    func retry() async throws {
        try await database.write(records: ["a", "b"].map { makeDeviceRecord(id: $0, model: "model-\($0)") })
        try await checkModels(["a"], requests: 1, records: 1)

        cloud.errors = [URLError(.timedOut)]
        await #expect(throws: URLError.self) {
            try await database.models(for: ["a", "b"])
        }

        cloud.errors = [CancellationError()]
        await #expect(throws: CancellationError.self) {
            try await database.models(for: ["a", "b"])
        }
        try await checkModels(["a", "b"], requests: 1, records: 1)
    }

    @Test("Backend copies share models but separate databases resolve the same UUID independently")
    func isolation() async throws {
        let id = UUID().uuidString
        let other = NativeDatabase.inMemory()
        try await database.write(record: makeDeviceRecord(id: id, model: "iPhone16,1"))
        try await other.write(record: makeDeviceRecord(id: id, model: "iPad14,1"))

        let copy = database
        #expect(try await database.models(for: [id]) == [id: "iPhone16,1"])
        cloud.resetRequests()
        #expect(try await other.models(for: [id]) == [id: "iPad14,1"])
        #expect(try await copy.models(for: [id]) == [id: "iPhone16,1"])
        #expect(cloud.requests.total == 0)

        let storage = try await database.resolveStorage()
        let recreated = NativeDatabase { storage }
        #expect(try await recreated.models(for: [id]) == [id: "iPhone16,1"])
        #expect(cloud.requests[.fetch] == 1)
    }

    @Test("Concurrent ranges share overlapping IDs even when the first caller cancels")
    func concurrentRanges() async throws {
        let cache = database.deviceModelCache
        let store = try await database.resolve()
        try await database.write(records: ["a", "b", "c"].map { makeDeviceRecord(id: $0, model: "model-\($0)") })
        cloud.resetRequests()

        let started = AsyncStream.makeStream(of: Void.self)
        let release = AsyncStream.makeStream(of: Void.self)

        let first = Task {
            try await cache.models(for: ["a", "b"]) { ids in
                started.continuation.yield()
                for await _ in release.stream { break }
                return try await store.fetch(entity: DeviceEntry.recordType, uuids: ids)
            }
        }

        for await _ in started.stream { break }
        let second = try await cache.models(for: ["b", "c"]) { ids in
            #expect(ids == ["c"])
            first.cancel()
            release.continuation.yield()
            return try await store.fetch(entity: DeviceEntry.recordType, uuids: ids)
        }

        await #expect(throws: CancellationError.self) { try await first.value }
        #expect(second == ["b": "model-b", "c": "model-c"])
        #expect(cloud.requests[.fetch] == 2)
        #expect(cloud.requests.records == 3)
        try await checkModels(["a", "b", "c"], requests: 0, records: 0)
    }

    @Test("Cancellation before a read starts sends no request")
    func cancelled() async throws {
        let database = database
        cloud.resetRequests()
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await database.models(for: ["a"])
        }

        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(cloud.requests.total == 0)
    }

    private func checkModels(_ devices: [String], requests: Int, records: Int) async throws {
        cloud.resetRequests()
        let models = try await database.models(for: devices)
        let ids = Set(devices).subtracting([""])

        #expect(models == Dictionary(uniqueKeysWithValues: ids.map { ($0, "model-\($0)") }))
        #expect(cloud.requests.total == requests)
        #expect(cloud.requests.records == records)
    }
}

extension NativeDatabase {
    fileprivate func models(for devices: [String]) async throws -> [String: String] {
        let sessions = devices.map { SeriesPoint(group: $0, date: TestDate.reference, value: 1) }
        return try await deviceModels(for: sessions, store: resolve())
    }
}
