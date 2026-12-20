//
// Copyright 2025 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import CoreData

@objc(SessionEntry)
package final class SessionEntry: LaunchScopeEntry {
    package static let recordType = Session.recordType

    @NSManaged var appVersion: String?
    @NSManaged var buildNumber: String?
    @NSManaged var endDate: Date?
    // Older sessions may have purged delivered events, so their total is unknown.
    @NSManaged var eventCount: NSNumber?
    @NSManaged var osVersion: String?
    @NSManaged var locale: String?
    @NSManaged var channel: String?
    @NSManaged var sessionID: UUID
    @NSManaged var scopedEntries: Set<SessionScopeEntry>

    func registerEvent() {
        guard let eventCount else {
            return
        }
        self.eventCount = NSNumber(value: eventCount.int64Value + 1)

        // Completion and recovery send the total. Only late events need a correction.
        if endDate != nil {
            requeue()
        }
    }

    override var references: Set<DateEntry> {
        scopedEntries
    }

    // A session spans an interval, so the launch that owns it only ends once the
    // session does — inferring a launch end from session start dates would close
    // the launch before its own sessions.
    override var latest: Date? {
        endDate ?? datePrimitive
    }

    override var isPurgeable: Bool {
        endDate != nil && launch?.isPurgeable != false
    }
}

extension SessionEntry: RecordEncodable {
    package var record: Record {
        var record = Record(recordType: Self.recordType, recordID: sessionID.uuidString)

        record["start_date"] = date
        record["end_date"] = endDate
        if endDate != nil {
            record["event_count"] = eventCount?.int64Value
        }

        record["session_id"] = sessionID.uuidString
        record["launch_id"] = launchID?.uuidString
        record["install_id"] = installID?.uuidString
        record["device_id"] = deviceID?.uuidString
        record["app_version"] = appVersion
        record["build_number"] = buildNumber
        record["os_version"] = osVersion
        record["locale"] = locale
        record["channel"] = channel

        record.setValues(metadata)

        return record
    }
}
