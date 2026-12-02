//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import NativeConnector
import Scout
import Testing

@testable import ScoutSeed

@MainActor
@Suite struct SeedWriterTests {
    @Test func stopsAfterConfirmedBatchAndResumesWithoutRepeatingIt() async throws {
        let destination = Destination()
        let journal = try makeJournal()
        let records = makeRecords(count: 210)
        var writer = makeWriter(destination, journal: journal)
        var stop = false

        let completed = try await writer.writeSlice(records, layer: 0, shouldStop: { stop }, didWrite: { _ in stop = true })
        #expect(!completed)
        let saved = try #require(try journal.load())
        #expect(saved.layers[0].slice?.offset == 200)
        #expect(saved.layers[0].slice?.pending == nil)

        writer.state = saved
        let resumed = try await writer.writeSlice(records, layer: 0, shouldStop: { false }, didWrite: { _ in })
        #expect(resumed)
        #expect(destination.sizes == [200, 10])
        #expect(destination.stored.count == 210)
    }

    @Test func rateLimitRetriesOnceAfterHintAndPacesTheNextBatch() async throws {
        let destination = Destination()
        destination.failure = SeedCloudFailure(kind: .throttle, retryAfter: 3, message: "rate limited")
        var delays: [TimeInterval] = []
        var writer = makeWriter(
            destination, journal: try makeJournal(),
            pause: {
                delays.append($0); return true
            })

        _ = try await writer.writeSlice(makeRecords(count: 203), layer: 0, shouldStop: { false }, didWrite: { _ in })
        #expect(delays == [3, 1])
        #expect(destination.sizes == [200, 200, 3])
        #expect(destination.lookups == 1)
    }

    @Test func sizeLimitSplitsAnAbsentBatch() async throws {
        let destination = Destination()
        destination.failure = SeedCloudFailure(kind: .batchSize, message: "batch too large")
        var writer = makeWriter(destination, journal: try makeJournal())

        _ = try await writer.writeSlice(makeRecords(count: 4), layer: 0, shouldStop: { false }, didWrite: { _ in })
        #expect(destination.sizes == [4, 2, 2])
        #expect(destination.lookups == 1)
        #expect(destination.stored.count == 4)
    }

    @Test func quotaStopsAndKeepsThePendingBatch() async throws {
        let destination = Destination()
        destination.failure = SeedCloudFailure(kind: .quota, message: "quota exhausted")
        let journal = try makeJournal()
        var writer = makeWriter(destination, journal: journal)
        await #expect(throws: SeedError.self) {
            _ = try await writer.writeSlice(makeRecords(count: 4), layer: 0, shouldStop: { false }, didWrite: { _ in })
        }
        let saved = try #require(try journal.load())
        #expect(saved.layers[0].slice?.offset == 0)
        #expect(saved.layers[0].slice?.pending == 4)
        #expect(destination.lookups == 0)
    }

    @Test func partiallyWrittenBatchIsNeverReplayed() async throws {
        let destination = Destination()
        destination.failure = SeedCloudFailure(kind: .throttle, message: "rate limited")
        destination.storeBeforeFailure = true
        let journal = try makeJournal()
        let records = makeRecords(count: 4)
        var writer = makeWriter(destination, journal: journal)
        await #expect(throws: SeedError.self) {
            _ = try await writer.writeSlice(records, layer: 0, shouldStop: { false }, didWrite: { _ in })
        }
        writer.state = try #require(try journal.load())
        await #expect(throws: SeedError.self) {
            _ = try await writer.writeSlice(records, layer: 0, shouldStop: { false }, didWrite: { _ in })
        }
        #expect(destination.sizes == [4])
        #expect(destination.lookups == 2)
    }

    private func makeRecords(count: Int) -> [Record] {
        (0..<count).map { Record(recordType: "Event", recordID: "test-\($0)") }
    }

    private func makeJournal() throws -> SeedJournal {
        try SeedJournal(directory: FileManager.default.temporaryDirectory.appendingPathComponent("scout-seed-test-\(UUID().uuidString)"))
    }

    private func makeWriter(_ destination: Destination, journal: SeedJournal, pause: @escaping (TimeInterval) async throws -> Bool = { _ in true }) -> SeedWriter {
        let end = Date(timeIntervalSince1970: 1_767_146_400).startOfHour
        var state = SeedState(end: end)
        _ = state.next(until: end, catchUpOnly: false)
        return SeedWriter(destination: destination, journal: journal, pause: pause, state: state)
    }

    private final class Destination: SeedDestination {
        var failure: SeedCloudFailure?
        var storeBeforeFailure = false
        var stored: Set<String> = []
        var sizes: [Int] = []
        var lookups = 0

        func write(_ records: [Record]) async throws {
            sizes.append(records.count)
            if let error = failure {
                failure = nil
                if storeBeforeFailure, let record = records.first {
                    stored.insert(record.recordID)
                }
                throw error
            }
            stored.formUnion(records.map(\.recordID))
        }

        func containsAny(_ records: [Record]) async throws -> Bool {
            lookups += 1
            return records.contains { stored.contains($0.recordID) }
        }
    }
}
