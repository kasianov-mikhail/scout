//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

struct IncidentSummary {
    let kind: IncidentKind
    let title: String
    let message: String
    let meta: String
    let cards: [IncidentSummaryCard]
    let affected: [IncidentAffected]
    let frames: [IncidentStackFrame]
    let stackCaption: String

    init<Element: Incident>(kind: IncidentKind, label: String, message: String?, group: IncidentGroup<Element>, breakdown: IncidentBreakdown?, cards: [IncidentSummaryCard], stack: [String]) {
        self.kind = kind
        self.title = group.name
        self.message = message ?? group.name
        self.meta = Self.metaText(label: label, version: group.firstAppVersion(in: breakdown), lastDate: group.lastDate)
        self.cards = cards
        self.affected = breakdown?.affected(devices: group.affectedDevices, sessions: group.affectedSessions) ?? []
        self.frames = IncidentStackFrame.frames(from: stack)
        self.stackCaption = kind.stackCaption
    }
}

extension IncidentSummary {
    private static func metaText(label: String, version: String?, lastDate: Date?) -> String {
        var parts = [label]
        if let version {
            parts.append("since \(version)")
        }
        if let lastDate {
            parts.append("last seen \(lastDate.relativeString)")
        }
        return parts.joined(separator: " · ")
    }
}
