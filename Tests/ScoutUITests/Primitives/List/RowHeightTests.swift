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

        #expect(try height(loading) == 321)
        #expect(try height(loaded) == 321)
        #expect(try height(EventView.PeriodPlaceholder(period: .week, delay: 0)) == 36.5)
    }

    @Test("Active and inactive connections use a regular row", arguments: [false, true])
    func connection(isActive: Bool) throws {
        let row = ConnectionRow(connection: [Connection].samples[0], isActive: isActive, action: {})
        #expect(try height(row) == 44)
    }

    @Test("Affected rows reserve space for the title, bar and legend")
    func affected() throws {
        let segment = Segment(label: "iPhone", count: 5, color: .red)
        let affected = IncidentAffected(title: "Devices", segments: [segment])
        #expect(try height(IncidentAffectedRow(affected: affected)) == 86)
    }

    @Test("Templates and alert rules use the same height before separators")
    func alerts() throws {
        for watch in AlertDraft.Watch.allCases {
            #expect(try height(AlertTemplateRow(watch: watch)) == 86)
        }

        for status in [AlertStatus.armedSample, .mutedSample, .firingSample] {
            let rule = AlertRuleRow(status: status, onDelete: {}, onMute: {}, onOpen: {})
            #expect(try height(rule) == 86)
        }
    }

    @Test("Changing the watched metric keeps the four options in place")
    func watchPicker() throws {
        for watch in AlertDraft.Watch.allCases {
            let option = AlertWatchPickerRow(watch: watch, isSelected: false)
            let selected = AlertWatchPickerRow(watch: watch, isSelected: true)
            #expect(try height(option) == 56)
            #expect(try height(selected) == 56)

            let picker = AlertWatchPicker(watch: watch, select: { _ in })
            #expect(try height(picker) == 226.5)
        }
    }

    @Test("Two-line alert controls use a single height")
    func alertControls() throws {
        let event = AlertEventCard(name: "Checkout", range: 1...4, isFailed: false, change: {})
        let notify = AlertNotifyCard(notifies: .constant(true))
        let sensitivity = AlertSensitivityCard(watch: .eventSpike, sensitivity: .constant(.normal), countIsBelow: false)

        #expect(try height(event) == 56)
        #expect(try height(notify) == 56)
        #expect(try height(sensitivity) == 56)
    }

    @Test("Settings and alert actions use the standard button height")
    func actionButtons() throws {
        let settings = SettingsButton(title: "Read", isEnabled: true, action: {})
        let alert = AlertActionButton(title: "Delete", color: .red, action: {})

        #expect(try height(settings) == 50)
        #expect(try height(alert) == 50)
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

        #expect(try height(storage) == 95.5)
        #expect(try height(address) == 95.5)
    }

    @Test("Alert summary columns keep their height during loading")
    func alertColumns() throws {
        let loading = AlertNowCard(status: nil, metric: .crashFreeSessions)
        let loaded = AlertNowCard(status: .firingSample, metric: .crashFreeSessions)
        let week = AlertWeekCard(week: nil, draft: AlertDraft(), isFailed: false)

        #expect(try height(loading) == 95.5)
        #expect(try height(loaded) == 95.5)
        #expect(try height(week) == 251.5)
    }

    @Test("Current and past network periods match their loading row", arguments: [false, true])
    func networkPeriods(isCurrent: Bool) throws {
        let row = NetworkLedgerRow(date: Date(), requests: 42, successRate: nil, p99: nil, isCurrent: isCurrent)
        let view = NetworkLedgerRowView(row: row, maxRequests: 60, label: .hour, component: .hour, showsDivider: false)
        let placeholder = NetworkLedgerRowView.Placeholder(index: 0, showsDivider: false)

        #expect(try height(view) == 44)
        #expect(try height(placeholder) == 44)
    }

    @Test("Retention weeks and device rows reserve a regular touch target")
    func regularRows() throws {
        let week = RetentionWeekRow(week: try #require([RetentionWeek].samples.first), maxInstalls: 100, showsDivider: false)
        let device = ModelDeviceRow(device: try #require(ModelDetail.sample.devices.first), maxSessions: 500)

        #expect(try height(week) == 44)
        #expect(try height(device) == 44.5)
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
