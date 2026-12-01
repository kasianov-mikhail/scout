//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

extension DemoScenario {
    struct InstallInfo {
        let id: UUID
        let device: DeviceInfo
        let date: Date
        let locale: String
        let channel: String

        func marker(_ type: String, key: String, at date: Date) -> Record {
            var record = Record(recordType: type, recordID: "\(id)-\(key)")
            record["date"] = date
            record["install_id"] = id.uuidString
            record["device_id"] = device.id.uuidString
            return record
        }

        func retention(_ milestone: RetentionMilestone, at date: Date) -> Record {
            var record = marker(RetentionMarkEntry.recordType, key: milestone.name, at: date)
            record["name"] = milestone.name
            record["os_version"] = device.os
            record["install_date"] = self.date
            return record
        }

        func firstSeen(_ name: String, version: String, at date: Date) -> Record {
            var record = marker(FirstSeenEntry.recordType, key: "\(name)-\(version)", at: date)
            record["name"] = name
            record["app_version"] = version
            return record
        }
    }
}
