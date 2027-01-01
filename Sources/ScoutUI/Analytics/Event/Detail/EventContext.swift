//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

struct EventContext: Equatable {
    let info: SessionInfo
    let eventCount: Int?

    var chips: [Chip] {
        var chips: [Chip] = []
        if let model = info.model.map(DeviceModel.init) {
            chips.append(Chip(text: model.name, monospaced: false))
        }
        if let osVersion = info.osVersion {
            chips.append(Chip(text: osVersion, monospaced: false))
        }
        if let version = info.version {
            chips.append(Chip(text: version, monospaced: true))
        }
        return chips
    }

    var sessionSummary: String {
        let time = info.startDate.map { eventContextTimeFormatter.string(from: $0) }
        let count = eventCount.map { $0 == 1 ? "1 event" : "\($0) events" }
        return [time, count].compactMap { $0 }.joined(separator: " · ")
    }

    struct Chip: Hashable {
        let text: String
        let monospaced: Bool
    }
}

extension EventContext {
    static var sample: EventContext {
        EventContext(info: .sample, eventCount: 12)
    }
}

private let eventContextTimeFormatter = DateFormatter(format: "HH:mm")
