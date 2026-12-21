//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

@MainActor
final class IncidentTilesProvider<Element: RecordDecodable & Incident>: ObservableObject, Provider {
    typealias Output = [IncidentTile<Element>]

    @Published var result: ProviderResult<[IncidentTile<Element>]>?
    @Published var message: Message?
    @Published var range: IncidentRange {
        didSet {
            if range != oldValue {
                loadedRange = nil
                result = nil
            }
        }
    }

    private var feed = IncidentProvider<Element>()
    private var loadedRange: Range<Date>?

    init(range: IncidentRange = .week, _ result: ProviderResult<[IncidentTile<Element>]>? = nil) {
        self.range = range
        self.result = result
    }

    func fetch(in database: DatabaseReader) async throws -> [IncidentTile<Element>] {
        try await fetch(in: database as IncidentReader & RecordReader)
    }

    func fetch(in database: IncidentReader & RecordReader) async throws -> [IncidentTile<Element>] {
        let now = Date()
        let current = range.range(now: now)
        let previous = range.previousRange(now: now)

        async let currentIndex = database.incidentIndex(recordType: Element.recordType, in: current)
        async let previousIndex = database.incidentIndex(recordType: Element.recordType, in: previous)

        if loadedRange != current {
            feed = IncidentProvider<Element>()
            loadedRange = current
        }

        let feed = self.feed
        async let details: Void = feed.fetchTileDetails(in: database, range: current)

        let index = try? await currentIndex
        let legacy = try await legacyRecords(in: database, index: index, range: current)
        let prior = try? await previousIndex
        let comparison = index?.isPartial == false && prior?.isPartial == false ? prior : nil

        try checkCurrent(feed)

        // Native already has the chart data. Symbols and descriptions can arrive later.
        let hasCharts = index?.hourlyCounts.isEmpty == false
        let awaitingDetails = feed.records == nil || (Element.kind != .hang && feed.keys.isEmpty)
        if hasCharts, awaitingDetails, result == nil {
            result = .success(IncidentTile.tiles(records: feed.records ?? [], keys: feed.keys, current: index, previous: comparison, range: current))
        }

        await details
        try checkCurrent(feed)

        if feed.records == nil, let error = feed.error {
            guard hasCharts else {
                throw error
            }
            message = feed.message
        }

        return IncidentTile.tiles(
            records: feed.records ?? [],
            legacy: legacy,
            keys: feed.keys,
            current: index,
            previous: comparison,
            range: current
        )
    }

    private func checkCurrent(_ feed: IncidentProvider<Element>) throws {
        try Task.checkCancellation()
        guard loadedRange != nil, self.feed === feed else {
            throw CancellationError()
        }
    }

    private func legacyRecords(in database: RecordReader, index: IncidentIndex?, range: Range<Date>) async throws -> [Element] {
        guard let bounds = index?.unkeyedRange(in: range) else {
            return []
        }
        return try await database.readAll(matching: Element.query(in: bounds), fields: Element.desiredKeys)
    }
}

extension IncidentIndex {
    fileprivate func unkeyedRange(in range: Range<Date>) -> Range<Date>? {
        guard let unkeyed else {
            return nil
        }
        let end = min(unkeyed.upperBound, range.upperBound)
        guard end > range.lowerBound else {
            return nil
        }
        return range.lowerBound..<end
    }
}

extension IncidentProvider {
    fileprivate func fetchTileDetails(in database: RecordReader, range: Range<Date>) async {
        if Element.kind == .hang {
            await fetchLatest(matching: Element.query(in: range), in: database)
        } else {
            await fetchLatest(in: database, range: range)
        }
    }
}
