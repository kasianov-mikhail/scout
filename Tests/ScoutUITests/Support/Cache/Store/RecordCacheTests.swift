//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import Testing

@testable import ScoutUI

func makeRecordCacheStorage(manager: FileManager = .default) throws -> RecordCacheStorage {
    let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    return RecordCacheStorage(directory: directory, manager: manager)
}

func makeRecordCache() throws -> RecordCache {
    RecordCache(storage: try makeRecordCacheStorage())
}

struct RecordCacheTests {
    func makeRecord(date: Date, name: String = "Session") -> Record {
        var record = Record(recordType: "MetricSeriesPoint", recordID: UUID().uuidString)
        record.fields["date"] = .date(date)
        record.fields["name"] = .string(name)
        record.fields["value"] = .int(5)
        return record
    }

    func date(_ interval: TimeInterval) -> Date {
        Date(timeIntervalSince1970: interval)
    }

    @Test("Stored records round-trip through the cache")
    func roundTrip() async throws {
        let cache = try makeRecordCache()
        let records = [makeRecord(date: date(100)), makeRecord(date: date(200))]

        await cache.store(records, for: "fp", covering: date(0)..<date(300))

        let cached = try #require(await cache.records(for: "fp", in: date(0)..<date(300)))
        #expect(cached.map(\.recordID) == records.map(\.recordID))
        #expect(cached.first?.fields == records.first?.fields)
        #expect(await cache.coveredRange(for: "fp") == date(0)..<date(300))
    }

    @Test("Contiguous stores extend the covered span in either order", arguments: [false, true])
    func extendsSpan(newestFirst: Bool) async throws {
        let cache = try makeRecordCache()
        let ranges = [date(0)..<date(300), date(300)..<date(600)]

        for range in newestFirst ? ranges.reversed() : ranges {
            await cache.store([makeRecord(date: range.lowerBound)], for: "fp", covering: range)
        }

        #expect(await cache.coveredRange(for: "fp") == date(0)..<date(600))

        let cached = try #require(await cache.records(for: "fp", in: date(0)..<date(600)))
        #expect(cached.count == 2)
    }

    @Test("A disjoint store replaces the previous span")
    func replacesDisjointSpan() async throws {
        let cache = try makeRecordCache()

        await cache.store([makeRecord(date: date(100))], for: "fp", covering: date(0)..<date(300))
        await cache.store([makeRecord(date: date(700))], for: "fp", covering: date(600)..<date(900))

        #expect(await cache.coveredRange(for: "fp") == date(600)..<date(900))

        let cached = try #require(await cache.records(for: "fp", in: date(0)..<date(900)))
        #expect(cached.count == 1)
        #expect(cached.first?.fields["date"] == .date(date(700)))
    }

    @Test("Overlapping stores do not duplicate records")
    func deduplicatesOverlap() async throws {
        let cache = try makeRecordCache()
        let record = makeRecord(date: date(100))

        await cache.store([record], for: "fp", covering: date(0)..<date(300))
        await cache.store([record], for: "fp", covering: date(0)..<date(300))

        let cached = try #require(await cache.records(for: "fp", in: date(0)..<date(300)))
        #expect(cached.count == 1)
    }

    @Test("Fingerprints are isolated from each other")
    func isolatesFingerprints() async throws {
        let cache = try makeRecordCache()

        await cache.store([makeRecord(date: date(100))], for: "a", covering: date(0)..<date(300))

        #expect(await cache.coveredRange(for: "b") == nil)

        let cached = try #require(await cache.records(for: "b", in: date(0)..<date(300)))
        #expect(cached.isEmpty)
    }

    @Test("A record without a date aborts the store")
    func abortsWithoutDate() async throws {
        let cache = try makeRecordCache()
        let record = Record(recordType: "MetricSeriesPoint", recordID: UUID().uuidString)

        await cache.store([record], for: "fp", covering: date(0)..<date(300))

        #expect(await cache.coveredRange(for: "fp") == nil)
    }

    @Test("Records outside the covered range are skipped")
    func skipsOutOfRange() async throws {
        let cache = try makeRecordCache()
        let records = [makeRecord(date: date(100)), makeRecord(date: date(500))]

        await cache.store(records, for: "fp", covering: date(0)..<date(300))

        let cached = try #require(await cache.records(for: "fp", in: date(0)..<date(900)))
        #expect(cached.count == 1)
        #expect(cached.first?.fields["date"] == .date(date(100)))
    }

    @Test("Clearing forgets every span and record")
    func clears() async throws {
        let cache = try makeRecordCache()

        await cache.store([makeRecord(date: date(100))], for: "fp", covering: date(0)..<date(300))
        await cache.removeAll()

        #expect(await cache.coveredRange(for: "fp") == nil)
        let cached = try #require(await cache.records(for: "fp", in: date(0)..<date(300)))
        #expect(cached.isEmpty)
        #expect(await cache.size == 0)
    }

    @Test("The size sums the stored payloads")
    func sumsPayloadSizes() async throws {
        let cache = try makeRecordCache()
        let records = [makeRecord(date: date(100)), makeRecord(date: date(200), name: "A longer series name")]
        let expected = try records.map { try JSONEncoder().encode($0).count }.reduce(0, +)

        #expect(await cache.size == 0)

        await cache.store(records, for: "fp", covering: date(0)..<date(300))

        #expect(await cache.size == Int64(expected))
    }

    @Test("Range predicates return only the requested prefix")
    func filtersByRange() async throws {
        let cache = try makeRecordCache()
        let records = [makeRecord(date: date(100)), makeRecord(date: date(200)), makeRecord(date: date(500))]

        await cache.store(records, for: "fp", covering: date(0)..<date(600))

        let inRange = try #require(await cache.records(for: "fp", in: date(0)..<date(300)))
        #expect(inRange.map(\.recordID) == Array(records.prefix(2)).map(\.recordID))
        #expect(await cache.coveredRange(for: "fp") == date(0)..<date(600))
    }

    @Test("A failed extension keeps the previous records and span")
    func keepsSpanAfterFailedExtension() async throws {
        let cache = try makeRecordCache()
        let records = [makeRecord(date: date(100)), makeRecord(date: date(200))]

        await cache.store(records, for: "fp", covering: date(0)..<date(300))
        await cache.insertInvalidSpan()
        await cache.store([makeRecord(date: date(400))], for: "fp", covering: date(200)..<date(600))

        #expect(await cache.coveredRange(for: "fp") == date(0)..<date(300))

        let cached = try #require(await cache.records(for: "fp", in: date(0)..<date(300)))
        #expect(cached.map(\.recordID) == records.map(\.recordID))
    }

    @Test("A failed reset leaves the range uncovered")
    func uncoversAfterFailedReset() async throws {
        let cache = try makeRecordCache()

        await cache.store([makeRecord(date: date(400))], for: "fp", covering: date(300)..<date(600))
        await cache.insertInvalidSpan()
        await cache.store([makeRecord(date: date(100))], for: "fp", covering: date(0)..<date(600))

        #expect(await cache.coveredRange(for: "fp") == nil)
    }

    @Test("A failed replace leaves the range uncovered")
    func uncoversAfterFailedReplace() async throws {
        let cache = try makeRecordCache()

        await cache.replace([makeRecord(date: date(100))], for: "fp", covering: date(0)..<date(300))
        await cache.insertInvalidSpan()
        await cache.replace([makeRecord(date: date(200))], for: "fp", covering: date(0)..<date(300))

        #expect(await cache.coveredRange(for: "fp") == nil)
    }
}

extension RecordCache {
    fileprivate func insertInvalidSpan() {
        guard let context else {
            return
        }

        context.performAndWait {
            _ = CachedSpan(context: context)
        }
    }
}
