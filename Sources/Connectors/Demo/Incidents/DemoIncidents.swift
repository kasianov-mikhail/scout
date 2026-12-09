//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

struct DemoIncidents {
    struct Point {
        let date: Date
        let version: String
        let installID: UUID
    }

    let records: [Record]
    let crashes: [Point]
    let hangs: [Point]

    init(scenario: DemoScenario) {
        var random = scenario.random(stream: 0xDEAD_FA11)
        var records: [Record] = []
        var crashes: [Point] = []
        var hangs: [Point] = []

        let dayNumber = scenario.day.demoDayNumber
        let crashSessionID = scenario.crashSession?.id

        for session in scenario.sessions {
            let span = max(1, session.end.timeIntervalSince(session.start))

            if session.id == crashSessionID {
                let sample = random.int(in: 0...Self.crashSignatures.count - 1)
                let signature = scenario.story == .badRelease ? Self.checkoutCrashSignature : Self.crashSignatures[sample]
                let date = session.start.addingTimeInterval(random.double(in: 0...span))
                let id = random.uuid()

                records.append(
                    session.versioned(
                        Crash(
                            name: signature.name,
                            fingerprint: "crash-\(signature.name)",
                            reason: signature.reason,
                            stackTrace: signature.frames,
                            date: date,
                            source: dayNumber.isMultiple(of: 2) ? .metricKit(windowStart: date.startOfDay) : .inProcess,
                            id: id.uuidString,
                            deviceID: session.device.id,
                            installID: session.install.id,
                            launchID: session.launchID,
                            sessionID: session.id
                        )
                        .record
                    )
                )
                crashes.append(
                    Point(
                        date: date,
                        version: session.version.version,
                        installID: session.install.id
                    )
                )
            }

            if random.double(in: 0...1) < 0.012 {
                let signature = Self.hangSignatures[random.int(in: 0...Self.hangSignatures.count - 1)]
                let date = session.start.addingTimeInterval(random.double(in: 0...span))
                let id = random.uuid()

                records.append(
                    session.versioned(
                        Hang(
                            name: signature.name,
                            fingerprint: CrashFingerprint(name: signature.name, reason: nil, stackTrace: signature.frames).value,
                            reason: signature.reason,
                            stackTrace: signature.frames,
                            duration: random.double(in: 0.3...6),
                            date: date,
                            id: id.uuidString,
                            deviceID: session.device.id,
                            installID: session.install.id,
                            launchID: session.launchID,
                            sessionID: session.id
                        )
                        .record
                    )
                )

                hangs.append(
                    Point(
                        date: date,
                        version: session.version.version,
                        installID: session.install.id
                    )
                )
            }
        }

        records.append(contentsOf: scenario.resourceRecords())

        self.records = records
        self.crashes = crashes
        self.hangs = hangs
    }
}
