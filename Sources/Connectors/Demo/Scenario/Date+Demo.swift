//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import CryptoKit
import Foundation
import Scout

private let demoEpoch = Date(timeIntervalSince1970: 1_577_836_800)
private let demoReleaseDays = 56

extension Date {
    func demoSeed(layer: Int, stream: UInt64) -> UInt64 {
        let dayNumber = Int64(timeIntervalSince1970 / .day)
        let key = "\(DemoGenerator.version):\(dayNumber):\(layer):\(stream)"
        return SHA256.hash(data: Data(key.utf8)).prefix(8).reduce(0) { ($0 << 8) | UInt64($1) }
    }

    var isDemoIncidentDay: Bool {
        let day = Int(startOfDay.timeIntervalSince(demoEpoch) / .day)
        let days = demoReleaseDays
        let offset = (day % days + days) % days
        return (8...10).contains(offset)
    }

    var demoDayNumber: Int {
        Int(timeIntervalSince1970 / .day)
    }

    var isDemoCrashDay: Bool {
        let dayNumber = demoDayNumber
        let isScheduledCrashDay = dayNumber.isMultiple(of: 19)
        let isIncidentCrashDay = isDemoIncidentDay && dayNumber.isMultiple(of: 3)
        return isScheduledCrashDay || isIncidentCrashDay
    }

    var demoAppVersion: DemoScenario.AppVersion {
        let index = Int(floor(timeIntervalSince(demoEpoch) / (.day * Double(demoReleaseDays))))
        return DemoScenario.AppVersion(index: index, version: "2.\(index).0", build: String(2000 + index))
    }
}
