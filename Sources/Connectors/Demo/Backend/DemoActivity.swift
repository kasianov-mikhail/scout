//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import ConnectorSupport
import Foundation
import Scout

struct DemoActivity {
    let points: [ActivityPoint]

    init(records: [Record], in range: Range<Date>) {
        let visits = records.compactMap { record -> DatedID? in
            guard record.recordType == VisitEntry.recordType, let date = record.demoDate, let device: String = record["device_id"] else {
                return nil
            }
            return DatedID(date: date, id: device)
        }
        points = ActivityPoint.points(
            visits: visits,
            in: range.lowerBound..<range.upperBound.startOfDay.addingDay()
        )
    }
}

struct DemoRetention {
    let installs: [DatedID]
    let sessions: [InstallSession]
    let crashes: [DatedID]
    let hangs: [DatedID]
    let now: Date

    init(records: [Record], now: Date) {
        var installs: [DatedID] = []
        var sessions: [InstallSession] = []
        var crashes: [DatedID] = []
        var hangs: [DatedID] = []

        for record in records {
            guard let date = record.demoDate, let install: String = record["install_id"] else {
                continue
            }

            switch record.recordType {
            case InstallEntry.recordType:
                installs.append(DatedID(date: date, id: install))
            case SessionEntry.recordType:
                sessions.append(InstallSession(install: install, date: date, os: record["os_version"]))
            case CrashEntry.recordType:
                crashes.append(DatedID(date: date, id: install))
            case HangEntry.recordType:
                hangs.append(DatedID(date: date, id: install))
            default:
                break
            }
        }

        self.installs = installs
        self.sessions = sessions
        self.crashes = crashes
        self.hangs = hangs
        self.now = now
    }

    func cohorts(in range: Range<Date>) -> [RetentionCohort] {
        RetentionCohort.cohorts(
            installs: installs,
            sessions: sessions,
            crashes: crashes,
            hangs: hangs,
            range: range,
            now: now
        )
    }
}
