//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

extension DemoScenario {
    func markers(incidents: DemoIncidents) -> [Record] {
        let sessionsByInstall = Dictionary(grouping: sessions, by: { $0.install.id })
        let crashes = Dictionary(grouping: incidents.crashes.sorted { $0.date < $1.date }, by: \.installID)
        let hangs = Dictionary(grouping: incidents.hangs.sorted { $0.date < $1.date }, by: \.installID)

        return installs.flatMap { install in
            var records = [install.retention(.install, at: install.date)]
            var previous: Date?
            var versions: Set<String> = []

            for session in sessionsByInstall[install.id, default: []] {
                let day = session.start.startOfDay

                if previous != day {
                    let days = previous.map { Int(day.timeIntervalSince($0) / .day) }
                    records += session.visitRecords(gap: min(days ?? VisitGapEntry.cap, VisitGapEntry.cap))
                    records.append(install.retention(.day(Int(day.timeIntervalSince(self.day) / .day)), at: session.start))
                    previous = day
                }

                if versions.insert(session.version.version).inserted {
                    records.append(install.firstSeen(Version.installMarker, version: session.version.version, at: session.start))
                    records.append(
                        Version(
                            appVersion: session.version.version, buildNumber: session.version.build,
                            launchID: session.launchID, installID: install.id, date: session.start,
                            id: "\(install.id)-release-\(session.version.version)"
                        )
                        .record
                    )
                }
            }

            if let crash = crashes[install.id]?.first {
                records.append(install.retention(.crash, at: crash.date))
            }
            if let hang = hangs[install.id]?.first {
                records.append(install.retention(.hang, at: hang.date))
            }

            var crashedVersions: Set<String> = []
            for crash in crashes[install.id, default: []] where crashedVersions.insert(crash.version).inserted {
                records.append(
                    install.firstSeen(
                        Version.crashMarker,
                        version: crash.version,
                        at: crash.date
                    )
                )
            }

            return records
        }
    }
}
