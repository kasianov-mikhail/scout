//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import CoreData

final class ScoutMergePolicy: NSMergePolicy {
    init() {
        super.init(merge: .mergeByPropertyObjectTrumpMergePolicyType)
    }

    override func resolve(optimisticLockingConflicts conflicts: [NSMergeConflict]) throws {
        for conflict in conflicts {
            guard let session = conflict.sourceObject as? SessionEntry, let count = session.eventCount else {
                continue
            }
            guard let original = session.committedValues(forKeys: ["eventCount"])["eventCount"] as? NSNumber, count.int64Value > original.int64Value else {
                continue
            }

            let snapshot = conflict.persistedSnapshot ?? conflict.cachedSnapshot

            if let stored = snapshot?["eventCount"] as? NSNumber {
                session.eventCount = NSNumber(value: stored.int64Value + (count.int64Value - original.int64Value))
            }

            if session.endDate == nil, snapshot?["endDate"] is Date {
                session.requeue()
            }
        }

        try super.resolve(optimisticLockingConflicts: conflicts)

        // Requeue can write the same values the sender originally read. Restore it after the property merge.
        for conflict in conflicts {
            guard let delivery = conflict.sourceObject as? DeliveryEntry, !delivery.isDeleted else {
                continue
            }

            let stored = conflict.persistedSnapshot ?? conflict.cachedSnapshot

            if isRequeued(conflict.objectSnapshot) || isRequeued(stored) {
                delivery.isPending = true
                delivery.attempts = 0
            }
        }
    }

    private func isRequeued(_ snapshot: [String: Any]?) -> Bool {
        snapshot?["isPending"] as? Bool == true && snapshot?["attempts"] as? Int == 0
    }

    override func resolve(constraintConflicts conflicts: [NSConstraintConflict]) throws {
        for conflict in conflicts {
            let donors = [conflict.databaseObject].compactMap(\.self) + conflict.conflictingObjects

            if let sessions = donors as? [SessionEntry] {
                let counts = sessions.compactMap { $0.eventCount?.int64Value }
                let total = counts.count == sessions.count ? NSNumber(value: counts.reduce(0, +)) : nil

                if let saved = conflict.databaseObject as? SessionEntry, saved.endDate != nil, let total, total != saved.eventCount {
                    saved.requeue()
                }

                for case let session as SessionEntry in conflict.conflictingObjects {
                    session.eventCount = total
                }
            }

            for object in conflict.conflictingObjects {
                backfill(object, from: donors)
            }
        }

        try super.resolve(constraintConflicts: conflicts)
    }

    private func backfill(_ object: NSManagedObject, from donors: [NSManagedObject]) {
        var keys = Array(object.entity.attributesByName.keys)
        keys += object.entity.relationshipsByName.filter { !$0.value.isToMany }.map(\.key)

        for key in keys where object.value(forKey: key) == nil {
            for donor in donors where donor !== object {
                if let value = donor.value(forKey: key) {
                    object.setValue(value, forKey: key)
                    break
                }
            }
        }
    }
}

extension NSMergePolicy {
    nonisolated(unsafe) static let scout: NSMergePolicy = ScoutMergePolicy()
}
