//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import ScoutDB

extension CatalogEntry {
    static func publishAll(into store: EntityStore) async throws {
        try await withThrowingTaskGroup(of: Void.self) { group in
            for entry in entries {
                group.addTask {
                    try await entry.publish(into: store)
                }
            }
            try await group.waitForAll()
        }
    }

    func publish(into store: EntityStore) async throws {
        try await declaration(on: store).reconcile()
    }

    private func declaration(on store: EntityStore) -> SchemaBuilder {
        var builder = store.schema(entity)

        for field in fields {
            builder = builder.field(field.name, field.type, .ungrouped)
        }
        for aggregate in aggregates {
            switch aggregate {
            case .count(let group, let date, let parts):
                builder = builder.count(by: group, at: date, parts: parts)
            case .sum(let field, let group, let date):
                builder = builder.sum(field, by: group, at: date)
            case .max(let field, let group, let date):
                builder = builder.max(field, by: group, at: date)
            }
        }

        return builder
    }
}
