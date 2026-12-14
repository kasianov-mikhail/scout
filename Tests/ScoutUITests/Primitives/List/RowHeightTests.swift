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
@Suite("Row heights")
struct RowHeightTests {
    @Test("Session skeletons reserve the same space as events and service steps")
    func sessionSkeleton() {
        for row in SessionSkeletonRow.samples {
            switch row.kind {
            case .event, .screen:
                #expect(row.height == 44)
            case .start, .gap, .end:
                #expect(row.height == 36)
            }
        }
    }

    @Test("Stats reserves the same space for separators before and after loading")
    func eventStats() throws {
        let loading = EventView.StatSection(stat: StatProvider(subject: .event("event")))
        let loaded = EventView.StatSection(stat: StatProvider(.success(.samples), subject: .event("event")))

        #expect(try height(loading) == 342.5)
        #expect(try height(loaded) == 342.5)
        #expect(try height(EventView.PeriodPlaceholder(period: .week, delay: 0)) == 41.5)
    }

    @Test("Alert state and the last separator leave the row height unchanged", arguments: [false, true])
    func alertRules(isLast: Bool) throws {
        for status in [AlertStatus.armedSample, .mutedSample, .firingSample] {
            let rule = AlertRuleRow(status: status, isLast: isLast, onDelete: {}, onMute: {}, onOpen: {})
            #expect(try height(rule) == 86)
        }
    }

    @Test("Changing the watched metric keeps the four options in place")
    func watchPicker() throws {
        for watch in AlertDraft.Watch.allCases {
            let picker = AlertWatchPicker(watch: watch, select: { _ in })
            #expect(try height(picker) == 222.5)
        }
    }

    @Test("Settings cards reserve space for their borders and internal separator")
    func settingsCards() throws {
        let value = SettingsReadoutRow(value: "1")
        let columns = SettingsColumnRow {
            SettingsColumn(title: "Events", value: "1", isLast: true)
        }

        #expect(try height(SettingsCard { value }) == 45)
        #expect(try height(SettingsCard { SendReadout(summary: .loading) }) == 45)

        let storage = SettingsCard {
            value
            columns
        }

        let address = SettingsCard {
            SettingsAddressRow(value: String(repeating: "abc", count: 40), action: {})
            columns
        }

        #expect(try height(storage) == 95)
        #expect(try height(address) == 90)
    }

    @Test("Network periods with a second label reserve a taller current row")
    func networkPeriods() {
        #expect(NetworkRange.today.currentRowHeight == 44)
        #expect(NetworkRange.week.currentRowHeight == 44)
        #expect(NetworkRange.year.currentRowHeight == 44)
        #expect(NetworkRange.yesterday.currentRowHeight == 40)
        #expect(NetworkRange.month.currentRowHeight == 40)
    }
}

@MainActor
private func height(_ view: some View) throws -> CGFloat {
    let content = view.frame(width: 402).dynamicTypeSize(.large).environment(\.displayScale, 2).environmentObject(Tint())
    let renderer = ImageRenderer(content: content)
    renderer.scale = 2
    let image = try #require(renderer.cgImage)
    return CGFloat(image.height) / renderer.scale
}
