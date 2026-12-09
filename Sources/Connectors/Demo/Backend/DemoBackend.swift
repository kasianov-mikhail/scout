//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

/// A selectable story for the local Scout demo.
public enum DemoStory: Sendable {
    case calmDay
    case badRelease
    case outage
}

extension Backend {
    /// A self-contained demo backend backed by a local, offline database that is
    /// preloaded with fabricated data covering every dashboard screen.
    ///
    /// Nothing here touches the network or iCloud: the returned backend reports
    /// itself reachable and answers every query from an in-memory corpus, so it
    /// can drive `scoutHome(isPresented:backends:)` for previews, screenshots,
    /// and App Store demos.
    ///
    /// - Parameter now: The end of the demo history. Passing `nil` uses the current date.
    /// - Returns: A `Backend` whose database is a seeded ``DemoDatabase``.
    ///
    public static func demo(now: Date? = nil) -> Backend {
        demo(now: now ?? Date(), startingAt: nil)
    }

    /// Creates an offline demo with the selected story in its recent history.
    public static func demo(story: DemoStory, now: Date? = nil) -> Backend {
        demo(now: now ?? Date(), startingAt: nil, story: story)
    }

    package static func demo(now: Date, startingAt: Date?, story: DemoStory? = nil) -> Backend {
        Backend(
            id: "scout.demo",
            database: DemoDatabase(now: now, startingAt: startingAt, story: story),
            displayName: "Demo",
            engine: .local,
            checkAccess: {}
        )
    }
}
