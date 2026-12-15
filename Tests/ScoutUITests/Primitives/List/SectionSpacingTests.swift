//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI
import Testing

@testable import ScoutUI

@MainActor
@Suite("Section spacing")
struct SectionSpacingTests {
    @Test("The first section has 16 pt sides and 12 pt above and below")
    func headerlessContent() throws {
        let section = ScoutUI.Section {
            Color.black.aspectRatio(1, contentMode: .fit)
        }

        let image = try renderSection(section)
        #expect(image.width == 804)
        #expect(image.height == (370 + 12 + 12) * 2)
    }

    @Test("The divider and header precede a single padded content stack")
    func headerAndContent() throws {
        let section = ScoutUI.Section {
            Header(title: "Releases")
            Separator()
        } content: {
            Color.black.frame(height: 29)
            Color.gray.frame(height: 24)
        }

        let image = try renderSection(section)
        #expect(image.height == (12 + 52 + 12 + 29 + 24 + 16) * 2 + 1)
    }

    @Test("The separator follows the full 52 pt header", arguments: [false, true])
    func customHeader(hasRecords: Bool) throws {
        let section = ScoutUI.Section(rowEdges: .vertical) {
            Header(title: "Occurrences")

            if hasRecords {
                Separator()
            }
        } content: {
            Color.black.frame(height: 44)
        }

        let image = try renderSection(section)
        #expect(image.height == (12 + 52 + 44 + 4) * 2 + (hasRecords ? 1 : 0))
    }

    @Test("Rows keep their built-in insets at the edges", arguments: [Edge.Set.top, .bottom, .vertical])
    func rowSpacing(edges: Edge.Set) throws {
        let section = ScoutUI.Section(rowEdges: edges) {
            Header(title: "Firing")
            Separator()
        } content: {
            Color.black.frame(height: 60).padding(edges, 12)
        }

        let image = try renderSection(section)
        #expect(image.height == (12 + 52 + 12 + 60 + 16) * 2 + 1)
    }

    @Test("Separators add one pixel after the header and between full-height rows at 2×", arguments: [36, 44, 56, 64, 86])
    func listInsets(height: Int) throws {
        let section = ScoutUI.Section(rowEdges: .vertical) {
            Header(title: "Sessions")
            Separator()
        } content: {
            Color.black.frame(height: CGFloat(height))
            Separator.dashed
            Color.gray.frame(height: CGFloat(height))
        }

        let image = try renderSection(section)
        #expect(image.height == (12 + 52 + 2 * height + 4) * 2 + 2)
    }

    @Test("A standalone list keeps 4 pt before the following section")
    func standaloneRows() throws {
        let content = ScoutUI.Section(rowEdges: .vertical) {
            Color.gray.frame(height: 44)
        }

        let image = try renderSection(content)
        #expect(image.height == (44 + 4) * 2)
    }
}

@MainActor
private func renderSection(_ section: some View) throws -> CGImage {
    let renderer = ImageRenderer(content: section.frame(width: 402).environment(\.displayScale, 2))
    renderer.scale = 2
    return try #require(renderer.cgImage)
}
