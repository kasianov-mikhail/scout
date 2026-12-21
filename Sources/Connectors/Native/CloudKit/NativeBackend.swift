//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import CloudKit
import Scout
import ScoutDB

private let stores = LazyTable<NativeDatabase.Storage>()

struct NativeDatabase: Sendable {
    struct Storage: Sendable {
        let store: EntityStore
        let registry: SchemaRegistry
        var cloud: (any CloudDatabase)? = nil
    }

    let resolveStorage: @Sendable () async throws -> Storage
    let flights = SeriesFlights()
    let deviceModelCache = DeviceModelCache()

    func resolve() async throws -> EntityStore {
        try await resolveStorage().store
    }
}

extension NativeDatabase.Storage {
    init(cloud: any CloudDatabase) {
        let registry = SchemaRegistry(database: cloud)
        self.init(store: EntityStore(database: cloud, registry: registry), registry: registry, cloud: cloud)
    }

    func prepare(checkAccess: AccessCheck) async throws {
        async let schemas: Void = registry.prefetchSchemas(for: CatalogEntry.entries.map(\.entity))
        try await checkAccess()
        try await schemas
        try Task.checkCancellation()
        try await CatalogEntry.publishAll(into: store, registry: registry)
    }
}

extension Backend {
    struct UnidentifiedContainerError: LocalizedError {
        let errorDescription: String? = "The CloudKit container carries no identifier"
    }

    public static func cloudKit(container: CKContainer) throws -> Backend {
        guard let id = container.containerIdentifier else {
            throw UnidentifiedContainerError()
        }

        let checkAccess: AccessCheck = { try await container.accountStatus().verify() }
        let storage = NativeDatabase.Storage(cloud: container.publicCloudDatabase)

        let database = NativeDatabase {
            do {
                return try await stores.value(id: id) {
                    try await storage.prepare(checkAccess: checkAccess)
                    return storage
                }
            } catch is Backend.AccountError {
                // Keep public reads available and let the next resolve retry publication.
                return storage
            }
        }

        return Backend(
            id: id,
            database: database,
            displayName: "iCloud",
            engine: .cloudKit,
            isServiceUnavailable: { error in
                let failure = error as NSError
                let underlying = failure.userInfo[NSUnderlyingErrorKey] as? NSError

                return [failure, underlying].compactMap { $0 }.contains {
                    $0.domain == CKErrorDomain && $0.code == CKError.serviceUnavailable.rawValue
                }
            },
            checkAccess: checkAccess
        )
    }
}
