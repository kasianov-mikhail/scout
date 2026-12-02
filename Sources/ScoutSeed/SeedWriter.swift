//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import NativeConnector
import Scout

@MainActor
protocol SeedDestination {
    func write(_ records: [Record]) async throws
    func containsAny(_ records: [Record]) async throws -> Bool
}

private let batchSize = 200

@MainActor
struct SeedWriter {
    let destination: any SeedDestination
    let journal: SeedJournal
    let pause: (TimeInterval) async throws -> Bool
    var onThrottle: (TimeInterval, TimeInterval) -> Void = { _, _ in }
    var state: SeedState
    private(set) var batchDelay: TimeInterval = 0

    func verifyPending(_ records: [Record], layer: Int) async throws {
        guard let slice = state.layers[layer].slice, let pending = slice.pending else {
            return
        }
        guard slice.offset >= 0, slice.offset <= records.count else {
            throw SeedError("The pending package does not match the generated slice.")
        }
        guard pending > 0, pending <= records.count - slice.offset else {
            throw SeedError("The pending package does not match the generated slice.")
        }
        try await requireAbsent(Array(records[slice.offset..<(slice.offset + pending)]), after: nil)
    }

    mutating func writeSlice(_ records: [Record], layer: Int, shouldStop: () -> Bool, didWrite: (Int) -> Void) async throws -> Bool {
        guard var slice = state.layers[layer].slice, slice.offset >= 0, slice.offset <= records.count else {
            throw SeedError("The checkpoint does not match the generated slice.")
        }
        var size = batchSize
        var retry = true

        if let pending = slice.pending {
            try await verifyPending(records, layer: layer)
            slice.pending = nil
            state.layers[layer].slice = slice
            try journal.save(state)
            size = pending
        }

        while slice.offset < records.count {
            guard !shouldStop() else { return false }
            if retry, batchDelay > 0 {
                guard try await pause(batchDelay), !shouldStop() else { return false }
            }
            let type = records[slice.offset].recordType
            let count = records[slice.offset...].prefix(size).prefix { $0.recordType == type }.count
            let batch = Array(records[slice.offset..<(slice.offset + count)])
            slice.pending = count
            state.layers[layer].slice = slice
            try journal.save(state)

            do {
                try await destination.write(batch)
            } catch {
                let cloudFailure = error as? SeedCloudFailure
                if cloudFailure?.kind == .quota {
                    throw failure(batch, after: error)
                }
                if cloudFailure?.kind == .batchSize, count > 1 {
                    try await requireAbsent(batch, after: error)
                    size = max(1, count / 2)
                    continue
                }
                if let cloudFailure, cloudFailure.kind == .throttle, retry {
                    let delay = cloudFailure.retryAfter ?? 30
                    batchDelay = min(30, max(1, batchDelay * 2))
                    onThrottle(delay, batchDelay)

                    guard !shouldStop(), try await pause(delay) else {
                        return false
                    }

                    try await requireAbsent(batch, after: error)
                    retry = false
                    continue
                }
                throw failure(batch, after: error)
            }

            slice.offset += count
            slice.pending = nil
            state.layers[layer].slice = slice
            try journal.save(state)
            didWrite(count)
            size = batchSize
            retry = true
        }

        state.finishSlice(at: layer)
        try journal.save(state)
        return true
    }

    private func requireAbsent(_ batch: [Record], after error: (any Error)?) async throws {
        let present: Bool
        do {
            present = try await destination.containsAny(batch)
        } catch {
            throw failure(batch, after: error)
        }
        if present {
            throw failure(batch, after: error)
        }
    }

    private func failure(_ batch: [Record], after error: (any Error)?) -> SeedError {
        let type = batch.first?.recordType ?? "unknown"
        let first = batch.first?.recordID ?? "unknown"
        let message = error.map { String(describing: $0) } ?? "Some records exist or their absence could not be verified. Aggregate completion is unknown."
        return SeedError("\(message) Pending \(type) batch (first ID \(first), \(batch.count) records).")
    }
}

extension CloudSeedDestination: SeedDestination {}
