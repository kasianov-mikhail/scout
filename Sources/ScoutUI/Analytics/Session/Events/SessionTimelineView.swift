//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct SessionTimelineView: View {
    let timeline: SessionTimeline

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                SessionHeader(info: timeline.info)

                Section(rowEdges: .vertical) {
                    Header(title: "Events", note: "from session start")
                    Separator()
                } content: {
                    ForEach(timeline.rows) { row in
                        SessionTimelineRowView(row: row, eventCount: timeline.closedSessionEventCount)
                            .padding(.horizontal, -.spaceGutter)
                    }
                }
            }
        }
        .scrollIndicators(.hidden)
    }
}

#Preview {
    NavigationStack {
        SessionTimelineView(timeline: .sample)
            .navigationTitle(en: "Session")
            .inlineNavigationTitle()
    }
}
