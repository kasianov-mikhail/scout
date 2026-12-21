//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import ScoutDB

struct DeviceFold {
    let sessions: [SeriesPoint]
    let systems: [SeriesPoint]
    let crashes: [SeriesPoint]
    let models: [String: String]

    var activities: [DeviceActivity] {
        slice.filter { $0.sessions > 0 }
    }

    var slice: [DeviceActivity] {
        var crashCounts: [String: (date: Date, count: Int)] = [:]
        for crash in crashes where crash.hasGroup {
            crashCounts[crash.group, default: (crash.date, 0)].count += Int(crash.value)
        }

        let latestSystems = latestSystems
        let sessions = sessions.filter(\.hasGroup)

        var devices = Dictionary(grouping: sessions, by: \.group).compactMap { device, points -> DeviceActivity? in
            guard let lastSeen = points.map(\.date).max() else {
                return nil
            }

            return DeviceActivity(
                deviceID: device,
                model: models[device],
                osVersion: latestSystems[device],
                lastSeen: lastSeen,
                sessions: Int(points.map(\.value).reduce(0, +)),
                crashes: crashCounts.removeValue(forKey: device)?.count ?? 0
            )
        }

        for (device, crashes) in crashCounts {
            devices.append(DeviceActivity(deviceID: device, model: nil, osVersion: nil, lastSeen: crashes.date, sessions: 0, crashes: crashes.count))
        }
        return devices.sorted { $0.deviceID < $1.deviceID }
    }

    private var latestSystems: [String: String] {
        var latest: [String: DatedSystem] = [:]

        for point in systems {
            guard let key = SystemScopedKey(key: point.group) else {
                continue
            }
            guard let system = key.system else {
                continue
            }
            if let current = latest[key.value], current.date >= point.date {
                continue
            }
            latest[key.value] = DatedSystem(date: point.date, system: system)
        }

        return latest.mapValues(\.system)
    }
}

private struct DatedSystem {
    let date: Date
    let system: String
}
