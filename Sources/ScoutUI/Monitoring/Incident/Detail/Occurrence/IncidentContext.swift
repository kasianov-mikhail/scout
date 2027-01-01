//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import Foundation

struct IncidentContext: Equatable {
    var model: String?
    var osVersion: String?
    var appVersion: String?
    var sessionStart: Date?
    var sessionEnd: Date?
    var eventCount: Int?

    var durationText: String? {
        guard let sessionStart, let sessionEnd, sessionEnd >= sessionStart else {
            return nil
        }
        let seconds = Int(sessionEnd.timeIntervalSince(sessionStart))
        if seconds < 60 {
            return "\(seconds) s"
        }
        if seconds < 3_600 {
            let minutes = seconds / 60
            let remainder = seconds % 60
            return remainder == 0 ? "\(minutes) min" : "\(minutes) min \(remainder) s"
        }
        let hours = seconds / 3_600
        let minutes = (seconds % 3_600) / 60
        return minutes == 0 ? "\(hours) h" : "\(hours) h \(minutes) min"
    }

    var eventText: String? {
        guard let eventCount else {
            return nil
        }
        return "\(eventCount) \(eventCount == 1 ? "event" : "events")"
    }

    var sessionText: String? {
        let parts = [durationText, eventText].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

extension IncidentContext {
    static var sample: IncidentContext {
        let start = Date(timeIntervalSince1970: 1_760_000_000)
        return IncidentContext(
            model: "iPhone16,1",
            osVersion: "iOS 17.4",
            appVersion: "3.2.0",
            sessionStart: start,
            sessionEnd: start.addingTimeInterval(221),
            eventCount: 24
        )
    }
}
