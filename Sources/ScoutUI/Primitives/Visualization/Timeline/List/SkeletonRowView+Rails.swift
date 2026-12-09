//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

extension SkeletonRowView {
    var rails: some View {
        let color = Color.timelineTrack
        let track = TimelineEntry.Lane(color: color, dashed: false, top: 0, bottom: 0)

        return TimelineRails(
            launch: row.track == .gap ? TimelineEntry.Lane(color: color, dashed: true, top: 0, bottom: 0) : track,
            session: row.track == .event ? track : nil,
            connector: connector(color: color),
            height: height,
            forkColor: color
        )
    }

    private func connector(color: Color) -> TimelineEntry.Connector? {
        switch row.track {
        case .fork:
            .fork
        case .merge:
            .merge(color: color, dashed: false)
        case .milestone, .event, .gap:
            nil
        }
    }
}
