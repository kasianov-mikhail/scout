//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI
import Testing

@testable import ScoutUI

struct AnchoredScrollTests {
    private let viewport = CGRect(x: 0, y: 116, width: 402, height: 672)

    @Test("Prepending sessions preserves the previous row's position below the toolbar")
    func prepend() throws {
        let row = CGRect(x: 0, y: 280, width: 402, height: 36)
        let anchor = try #require(row.scrollAnchor(in: viewport))
        let displacement: CGFloat = 13 * 116

        let translated = row.offsetBy(dx: 0, dy: displacement)
        let offset = translated.minY + row.height * anchor.y - (viewport.minY + viewport.height * anchor.y)
        #expect(abs(offset - displacement) < 0.001)
    }

    @Test("Leaving the first session while a page loads does not pull the reader back")
    func offscreen() {
        let row = CGRect(x: 0, y: 12, width: 402, height: 36)
        #expect(row.scrollAnchor(in: viewport) == nil)
        #expect(row.scrollAnchor(in: .zero) == nil)
    }

    @Test("A short history leaves room to center the focused row on either edge")
    func edges() {
        let entries = [makeEntry(height: 36), makeEntry(height: 44), makeEntry(height: 36)]
        let spacing = TimelineSpacing(entries: entries, focus: 1, height: viewport.height)

        #expect(spacing.top + 36 + 22 == viewport.height / 2)
        #expect(spacing.bottom + 36 + 22 == viewport.height / 2)

        for index in [0, 2] {
            let edge = TimelineSpacing(entries: entries, focus: index, height: viewport.height)
            #expect(edge.top + (index == 0 ? 0 : 80) + 18 == viewport.height / 2)
            #expect(edge.bottom + (index == 2 ? 0 : 80) + 18 == viewport.height / 2)
        }
    }

    @Test("An unfocused device and a long history keep their normal spacing")
    func normalSpacing() {
        let entries = (0..<25).map { _ in makeEntry(height: 36) }

        for index in [nil, 12] {
            let spacing = TimelineSpacing(entries: entries, focus: index, height: viewport.height)
            #expect(spacing.top == 8)
            #expect(spacing.bottom == 0)
        }
    }
}

private func makeEntry(height: CGFloat) -> TimelineEntry {
    TimelineEntry(
        id: UUID().uuidString, kind: .event, height: height, launch: nil, session: nil, connector: nil, marker: nil,
        title: .init(text: "", font: .sansRow, color: .primary),
        subtitle: nil, time: nil, chip: nil, tint: nil
    )
}
