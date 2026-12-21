//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import SwiftUI

@MainActor
final class TimelineProvider: ObservableObject {
    @Published var result: Result<Rail, Error>? {
        didSet {
            updateDerivedState()
        }
    }

    private(set) var entries: [TimelineEntry] = []
    private(set) var exportText: String?

    var incidents = TimelineIncidents()

    private var loader = TimelinePageLoader()

    var older: RailLane { loader.older }
    var newer: RailLane { loader.newer }

    func start(feed: TimelineFeed, anchor: TimelineAnchor?, focus: TimelineFocus?) async {
        loader.cancel()
        let loader = TimelinePageLoader(focus: focus)
        self.loader = loader

        incidents = TimelineIncidents()
        result = nil

        do {
            let page = try await loader.load(feed: feed, anchor: anchor)
            guard !loader.isCancelled else {
                return
            }

            incidents = page.incidents
            result = .success(page.rail)
        } catch is CancellationError {
            return
        } catch {
            if !loader.isCancelled {
                result = .failure(error)
            }
        }
    }

    private func updateDerivedState() {
        switch result {
        case .success(let rail):
            entries =
                TimelineRows(
                    rail: rail,
                    incidents: incidents,
                    focus: loader.focus,
                    now: Date(),
                    reachesStart: older.pendingInstalls.isEmpty && !older.isLoading,
                    reachesEnd: newer.pendingInstalls.isEmpty && !newer.isLoading
                ).entries
            exportText = TimelineExport(rail: rail).text
        case .failure, nil:
            entries = []
            exportText = nil
        }
    }
}
