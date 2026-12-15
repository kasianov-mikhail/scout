//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import SwiftUI

extension TimelineRowsBuilder {
    mutating func appendLaunchCrash(_ crash: Crash, date: Date) {
        let focused = focus?.id == crash.id

        entries.append(
            TimelineEntry(
                id: crash.id,
                kind: .crash,
                height: Self.rowHeight,
                launch: TimelineEntry.Lane(color: .timelineLaunch, dashed: false, top: 0, bottom: Self.rowHeight / 2),
                session: nil,
                connector: nil,
                marker: .incident(.crash),
                title: .init(text: "Crash", font: .sansSubheadline, color: .timelineCrashInk),
                subtitle: .init(text: crash.noSessionSubtitle, font: .monoValue, color: .timelineMuted),
                time: date.timelineSecond,
                chip: focused ? focus?.chip : nil,
                tint: focused ? Color.timelineCrash.opacity(0.1) : nil
            )
        )
    }

    mutating func appendClose(_ launch: Launch, date: Date) {
        entries.append(
            TimelineEntry(
                id: "close-\(launch.id)",
                kind: .close,
                height: Self.rowHeight,
                launch: TimelineEntry.Lane(color: .timelineLaunch, dashed: false, top: 0, bottom: Self.rowHeight / 2),
                session: nil,
                connector: nil,
                marker: .milestone(symbol: "stop.fill", color: .timelineLaunch),
                title: .init(text: "App closed", font: .sansRowStrong, color: .primary),
                subtitle: nil,
                time: date.timelineTime,
                chip: nil,
                tint: nil
            )
        )
    }

    mutating func appendUnknown(_ root: LaunchRoot, crashes: [Crash]) {
        let lastSeen = activityEnd(root, crashes: crashes)

        entries.append(
            TimelineEntry(
                id: "unknown-\(root.launch.id)",
                kind: .unknown,
                height: Self.rowHeight,
                launch: TimelineEntry.Lane(color: .timelineLaunch, dashed: false, top: 0, bottom: Self.rowHeight / 2),
                session: nil,
                connector: nil,
                marker: .milestone(symbol: "questionmark", color: .timelineUnknown),
                title: .init(text: "App end not recorded", font: .sansRow, color: .timelineMuted),
                subtitle: .init(text: "last seen \(lastSeen.timelineTime)", font: .sansCaption, color: .timelineMuted),
                time: nil,
                chip: nil,
                tint: nil
            )
        )
    }
}

extension Crash {
    fileprivate var noSessionSubtitle: String {
        if case .metricKit = source {
            return "no session · MetricKit"
        }
        return "no session"
    }
}
