//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import Scout
import SwiftUI

struct IncidentContextRows<Element: Incident & IncidentDetailInfo>: View {
    let element: Element
    let group: IncidentGroup<Element>?
    let context: IncidentContext?
    let isLoading: Bool
    var fullyLoading = false

    var body: some View {
        if hasDevice {
            deviceRow
        }
        if let sessionID = element.sessionID {
            sessionRow(sessionID)
        }
        if let deviceID = element.deviceID {
            timelineRow(deviceID)
        }
        if let group {
            groupRow(group)
        }
    }

    private var hasDevice: Bool {
        element.deviceID != nil
    }

    private var hasSession: Bool {
        element.sessionID != nil
    }

    private var hasTimeline: Bool {
        element.deviceID != nil
    }

    private var hasGroup: Bool {
        group != nil
    }

    private var deviceRow: some View {
        IncidentContextRow(
            systemImage: "iphone",
            color: .fillAccent,
            label: isLoading ? nil : deviceLabel,
            value: isLoading ? nil : context?.osVersion,
            skeleton: isLoading,
            showsDivider: hasSession || hasTimeline || hasGroup,
            delay: 0.4
        )
    }

    private var deviceLabel: String {
        context?.model.map { DeviceModel(identifier: $0).name } ?? "Device"
    }

    private func sessionRow(_ sessionID: UUID) -> some View {
        NavigationLink {
            SessionInspector(sessionID: sessionID, deviceID: element.deviceID)
        } label: {
            IncidentContextRow(
                systemImage: "list.bullet.rectangle.portrait",
                color: .fillResource,
                label: fullyLoading ? nil : "Session",
                value: isLoading ? nil : sessionValue(sessionID),
                skeleton: isLoading,
                showsDivider: hasTimeline || hasGroup,
                delay: 0.48,
                skeletonLabelWidth: 56
            )
        }
        .buttonStyle(.solid)
    }

    private func sessionValue(_ sessionID: UUID) -> String {
        context?.sessionText ?? ExportFormat.shortID(sessionID)
    }

    private func timelineRow(_ deviceID: UUID) -> some View {
        NavigationLink {
            Timeline(deviceID: deviceID, focus: element.detailFocus)
        } label: {
            IncidentContextRow(
                systemImage: "calendar.day.timeline.left",
                color: .fillAccent,
                label: fullyLoading ? nil : "Timeline",
                value: isLoading ? nil : "this device",
                skeleton: isLoading,
                showsDivider: hasGroup,
                delay: 0.56,
                skeletonLabelWidth: 60
            )
        }
        .buttonStyle(.solid)
    }

    private func groupRow(_ group: IncidentGroup<Element>) -> some View {
        IncidentContextRow(
            systemImage: "square.on.square",
            color: Element.kind.color,
            label: fullyLoading ? nil : element.detailGroupTitle,
            value: fullyLoading ? nil : groupText(group),
            skeleton: fullyLoading,
            showsDivider: false,
            delay: 0.64,
            skeletonLabelWidth: groupLabelWidth
        )
    }

    private var groupLabelWidth: CGFloat {
        switch Element.kind {
        case .crash:
            80
        case .hang:
            78
        case .resource:
            108
        }
    }

    private func groupText(_ group: IncidentGroup<Element>) -> String {
        let count = group.count == 1 ? element.detailCount : "\(element.detailCount)s"
        let devices = group.affectedDevices == 1 ? "device" : "devices"
        return "\(group.occurrencesText) \(count) · \(group.devicesText) \(devices)"
    }
}
