//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

extension DemoScenario {
    struct SessionInfo {
        let id: UUID
        let install: InstallInfo
        let launchID: UUID
        let start: Date
        let end: Date
        let version: AppVersion

        var device: DeviceInfo { install.device }

        func versioned(_ record: Record) -> Record {
            var record = record
            record["app_version"] = version.version
            return record
        }

        func visitRecords(gap: Int) -> [Record] {
            let dateKey = start.startOfDay.millisecondsSince1970
            var visit = install.marker(VisitEntry.recordType, key: "visit-\(dateKey)", at: start)
            visit["launch_id"] = launchID.uuidString
            var stamp = install.marker(VisitGapEntry.recordType, key: "gap-\(dateKey)", at: start)
            stamp["launch_id"] = launchID.uuidString
            stamp["gap"] = String(gap)
            stamp["app_version"] = version.version
            return [visit, stamp]
        }
    }
}
