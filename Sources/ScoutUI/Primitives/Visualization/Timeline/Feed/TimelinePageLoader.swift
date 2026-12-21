//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

@MainActor
final class TimelinePageLoader {
    let older = RailLane(ascending: false)
    let newer = RailLane(ascending: true)
    let focus: TimelineFocus?

    private var invalidated = false

    var isCancelled: Bool {
        invalidated || Task.isCancelled
    }

    init(focus: TimelineFocus? = nil) {
        self.focus = focus
    }

    func cancel() {
        invalidated = true
        older.reset(anchor: nil)
        newer.reset(anchor: nil)
    }

    func load(feed: TimelineFeed, anchor: TimelineAnchor?) async throws -> (rail: Rail, incidents: TimelineIncidents) {
        async let rail = feed.rail()
        async let incidents = feed.incidents()

        let history = try await rail
        try checkCancellation()

        async let versions = feed.versions(installIDs: history.installs.compactMap(\.install.installID))
        var page = try await firstPage(of: history, anchor: anchor, in: feed.database)
        if let sessionAnchor = try await fallbackAnchor(in: page, feed: feed) {
            page = try await firstPage(of: history, anchor: sessionAnchor, in: feed.database)
        }

        var details = try await incidents
        details.versions = try await versions
        try checkCancellation()
        return (history.merged(sessions: page.sessions, events: page.events), details)
    }

    private typealias Page = (sessions: [Session], events: [Event])

    private func fallbackAnchor(in page: Page, feed: TimelineFeed) async throws -> TimelineAnchor? {
        guard let sessionID = focus?.sessionID, !page.sessions.contains(where: { $0.sessionID == sessionID }) else {
            return nil
        }
        guard !older.pendingInstalls.isEmpty || !newer.pendingInstalls.isEmpty else {
            return nil
        }

        return try await feed.anchor(for: sessionID)
    }

    private func firstPage(of rail: Rail, anchor: TimelineAnchor?, in database: RecordReader) async throws -> Page {
        try checkCancellation()

        let split = rail.split(anchor: anchor)
        let date = split == nil ? nil : anchor?.date
        older.reset(anchor: date)
        newer.reset(anchor: date)
        older.pendingInstalls = split?.older ?? []
        newer.pendingInstalls = split?.newer ?? rail.installs.compactMap(\.install.installID)

        async let before = load(older, in: database)
        async let after = load(newer, in: database)
        let (past, future) = try await (before, after)
        try checkCancellation()
        return (past.sessions + future.sessions, past.events + future.events)
    }

    private func load(_ lane: RailLane, in database: RecordReader) async throws -> Page {
        try checkCancellation()
        guard !lane.pendingInstalls.isEmpty else {
            return ([], [])
        }
        return try await lane.loadMore(in: database, focusSessionID: focus?.sessionID)
    }

    private func checkCancellation() throws {
        if isCancelled {
            throw CancellationError()
        }
    }
}
