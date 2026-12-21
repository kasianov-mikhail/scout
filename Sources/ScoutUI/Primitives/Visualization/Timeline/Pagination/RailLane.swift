//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

@MainActor
final class RailLane: ObservableObject {
    var anchorDate: Date?

    let ascending: Bool

    init(ascending: Bool) {
        self.ascending = ascending
    }

    @Published var pendingInstalls: [UUID] = []
    @Published var isLoading = false

    private var cursor: RecordCursor?
    private var generation = Epoch()
    private var isFetching = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func reset(anchor: Date?) {
        generation = Epoch()
        pendingInstalls = []
        cursor = nil
        anchorDate = anchor
        isLoading = false
    }

    func loadMore(in database: RecordReader, focusSessionID: UUID? = nil) async throws -> (sessions: [Session], events: [Event]) {
        let generation = generation
        var isCancelled: Bool { Task.isCancelled || generation != self.generation }

        while isFetching {
            await withCheckedContinuation { waiters.append($0) }
        }

        guard !isCancelled, cursor != nil || !pendingInstalls.isEmpty else {
            throw CancellationError()
        }

        isFetching = true
        isLoading = true

        defer {
            isFetching = false
            let parked = waiters
            waiters = []
            parked.forEach { $0.resume() }

            if generation == self.generation {
                isLoading = false
            }
        }

        do {
            let sessionChunk = try await chunk(in: database, focusSessionID: focusSessionID)
            guard !isCancelled else {
                throw CancellationError()
            }

            let sessions = try sessionChunk.records.map(Session.init)
            let events = try await Event.fetch(sessionIDs: sessions.compactMap(\.sessionID), in: database)
            guard !isCancelled else {
                throw CancellationError()
            }

            cursor = sessionChunk.cursor
            if cursor == nil {
                pendingInstalls = []
            }

            return (sessions, events)
        } catch _ where isCancelled {
            throw CancellationError()
        }
    }

    private func chunk(in database: RecordReader, focusSessionID: UUID?) async throws -> RecordChunk {
        if let cursor {
            return try await cursor.next()
        }

        let page = try await Session.fetchChunk(
            installIDs: pendingInstalls,
            anchor: anchorDate,
            ascending: ascending,
            limit: 25,
            in: database
        )

        let focusIndex = focusSessionID.flatMap { id in
            page.records.firstIndex { $0["session_id"] == id.uuidString }
        }
        let count = max(12, (focusIndex ?? -1) + 1)

        guard page.records.count > count else {
            return page
        }

        let remainder = RecordChunk(
            records: Array(page.records.dropFirst(count)),
            cursor: page.cursor
        )

        return RecordChunk(records: Array(page.records.prefix(count)), cursor: RecordCursor { remainder })
    }
}
