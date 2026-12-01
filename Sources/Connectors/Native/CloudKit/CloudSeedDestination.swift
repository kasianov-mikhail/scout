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

@MainActor
package struct CloudSeedDestination {
    package static let containerID = "iCloud.dev.kasianov.scout-demo"

    private let cloud: CKDatabase
    private let database: any Database

    package init() async throws {
        let container = CKContainer(identifier: Self.containerID)
        let backend = try Backend.cloudKit(container: container)
        try await backend.checkAccess?()
        self.cloud = container.publicCloudDatabase
        self.database = backend.database
    }

    package func claim(owner: UUID, allowCreation: Bool) async throws {
        let id = CKRecord.ID(recordName: "scout-demo-seed-owner")
        // The pinned ScoutDB schema has an indexed string slot on Entity. Leave
        // the logical entity name unset so ScoutDB catalog queries omit the marker.
        if let marker = try await cloud.fetchRecord(id: id) {
            guard marker["s_00"] as? String == owner.uuidString else {
                throw SeedClaimError(message: "The CloudKit dataset belongs to another checkpoint. Restore the original checkpoint.")
            }
            return
        }

        guard allowCreation else {
            throw SeedClaimError(message: "The CloudKit dataset marker is missing. Restore the matching CloudKit workspace.")
        }

        let marker = CKRecord(recordType: "Entity", recordID: id)
        marker["s_00"] = owner.uuidString

        for (_, result) in try await cloud.saveIfUnchanged([marker]) {
            _ = try result.get()
        }
        guard let claimed = try await cloud.fetchRecord(id: id), claimed["s_00"] as? String == owner.uuidString else {
            throw SeedClaimError(message: "Could not verify the CloudKit dataset marker.")
        }
    }

    package func write(_ records: [Record]) async throws {
        do {
            try await database.write(records: records)
        } catch {
            if let failure = SeedCloudFailure(error) {
                throw failure
            }
            throw error
        }
    }

    package func containsAny(_ records: [Record]) async throws -> Bool {
        let ids = records.map { CKRecord.ID(recordName: $0.recordID) }
        return try await !cloud.fetchRecords(ids: ids).isEmpty
    }
}

private struct SeedClaimError: LocalizedError {
    let message: String

    var errorDescription: String? { message }
}

package struct SeedCloudFailure: LocalizedError {
    package enum Kind {
        case throttle
        case batchSize
        case quota
    }

    package let kind: Kind
    package let retryAfter: TimeInterval?
    package let errorDescription: String?

    package init(kind: Kind, retryAfter: TimeInterval? = nil, message: String) {
        self.kind = kind
        self.retryAfter = retryAfter
        self.errorDescription = message
    }

    fileprivate init?(_ error: any Error) {
        guard let cloudError = error as? CKError else {
            return nil
        }
        let representative: CKError

        if cloudError.code == .partialFailure, let failures = cloudError.partialErrorsByItemID?.values {
            let errors = failures.compactMap { $0 as? CKError }
            if let quota = errors.first(where: { $0.code == .quotaExceeded }) {
                representative = quota
            } else if let first = errors.first, errors.count == failures.count, errors.allSatisfy({ $0.code == first.code }) {
                representative = first
            } else {
                return nil
            }
        } else {
            representative = cloudError
        }

        let kind: Kind
        switch representative.code {
        case .requestRateLimited, .zoneBusy:
            kind = .throttle
        case .limitExceeded:
            kind = .batchSize
        case .quotaExceeded:
            kind = .quota
        default:
            return nil
        }

        self.init(kind: kind, retryAfter: representative.retryAfterSeconds, message: String(describing: error))
    }
}
