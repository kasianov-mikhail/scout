//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

#if SCOUT_AGGREGATE_SEED
    import CloudKit
    import Scout
    import ScoutDB

    @_spi(AggregateSeeding)
    public struct AggregateSeedDestination {
        private let cloud: any CloudDatabase
        private let registry: SchemaRegistry
        private let store: EntityStore

        public init(database: any CloudDatabase, registry: SchemaRegistry, store: EntityStore) {
            self.cloud = database
            self.registry = registry
            self.store = store
        }

        public func prepare(owner: String) async throws {
            let markerID = CKRecord.ID(recordName: "scout-aggregate-seed-owner")

            if let marker = try await cloud.fetchRecord(id: markerID) {
                guard marker["s_00"] as? String == owner else {
                    throw SeedError.occupied
                }
            } else {
                for entry in CatalogEntry.entries {
                    guard try await registry.publishedSchema(for: entry.entity) == nil else {
                        throw SeedError.occupied
                    }
                }

                let marker = CKRecord(recordType: "Entity", recordID: markerID)
                marker["s_00"] = owner
                for (_, result) in try await cloud.saveIfUnchanged([marker]) {
                    _ = try result.get()
                }
            }

            try await CatalogEntry.publishAll(into: store, registry: registry)
        }

        public func writeControls(_ input: AggregateSeedInput) async throws {
            let storage = NativeDatabase.Storage(store: store, registry: registry)
            try await NativeDatabase(resolveStorage: { storage }).write(records: input.records)
        }

        private enum SeedError: LocalizedError {
            case occupied

            var errorDescription: String? {
                switch self {
                case .occupied:
                    "Use a fresh CloudKit Development container. This one already contains a Scout schema or belongs to another seed."
                }
            }
        }
    }

    extension CKContainer {
        @_spi(AggregateSeeding)
        public func verifySeedAccount() async throws {
            try await accountStatus().verify()
        }
    }
#endif
