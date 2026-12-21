//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import SwiftUI

struct TimelineList<Pagination: View>: View {
    let entries: [TimelineEntry]
    let focusID: String?

    @ViewBuilder let older: () -> Pagination
    @ViewBuilder let newer: () -> Pagination

    var body: some View {
        let index = focusID.flatMap { id in entries.firstIndex { $0.id == id } }
        let firstSessionID = entries.first { $0.kind == .fork || $0.kind == .loop }?.id

        AnchoredScroll(id: index.map { entries[$0].id }, firstSessionID: firstSessionID) { height in
            let spacing = TimelineSpacing(entries: entries, focus: index, height: height)
            rows(firstSessionID: firstSessionID, spacing: spacing)
        }
    }

    private func rows(firstSessionID: String?, spacing: TimelineSpacing) -> some View {
        LazyVStack(spacing: 0) {
            Color.clear.frame(height: spacing.top)

            older()

            ForEach(entries) { entry in
                TimelineRow(entry: entry)

                    .background {
                        if entry.id == firstSessionID {
                            GeometryReader { geo in
                                Color.clear.preference(key: FirstSessionFrameKey.self, value: geo.frame(in: .global))
                            }
                        }
                    }

                    .id(entry.id)
            }

            newer()
            Color.clear.frame(height: spacing.bottom)
        }
    }
}

struct TimelineSpacing {
    private(set) var top: CGFloat = 8
    private(set) var bottom: CGFloat = 0

    init(entries: [TimelineEntry], focus: Int?, height: CGFloat) {
        guard let focus else {
            return
        }

        let half = (height - entries[focus].height) / 2
        var before = half
        var after = half

        for entry in entries[..<focus].reversed() {
            before -= entry.height
            if before <= top { break }
        }

        for entry in entries[(focus + 1)...] {
            after -= entry.height
            if after <= bottom { break }
        }

        top = max(top, before)
        bottom = max(bottom, after)
    }
}

extension Collection {
    subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

#Preview {
    TimelineList(
        entries: [],
        focusID: nil,
        older: { EmptyView() },
        newer: { EmptyView() }
    )
}
