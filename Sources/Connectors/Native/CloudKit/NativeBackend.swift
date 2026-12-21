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

extension Backend {
    struct UnidentifiedContainerError: LocalizedError {
        let errorDescription: String? = "The CloudKit container carries no identifier"
    }

    public static func cloudKit(container: CKContainer) throws -> Backend {
        guard let id = container.containerIdentifier else {
            throw UnidentifiedContainerError()
        }

        let cloud = container.publicCloudDatabase
        let registry = SchemaRegistry(database: cloud)
        let store = EntityStore(database: cloud, registry: registry)
        let storage = NativeDatabase.Storage(store: store, registry: registry, cloud: cloud)

        let database = NativeDatabase {
            do {
                return try await stores.value(id: id) {
                    try await container.accountStatus().verify()
                    try await CatalogEntry.publishAll(into: store, registry: registry)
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
            checkAccess: { try await container.accountStatus().verify() }
        )
    }
}
