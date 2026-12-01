//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

extension DemoScenario {
    func resourceRecords() -> [Record] {
        var resourceRandom = random(stream: 0x5E5_0C3E)
        var records: [Record] = []

        for session in sessions {
            let roll = resourceRandom.double(in: 0...1)
            let kind: ResourceKind? = roll < 0.004 ? .cpu : roll < 0.006 ? .diskWrite : nil
            if let kind {
                records.append(
                    session.versioned(
                        ResourceException(
                            name: kind.demoName,
                            fingerprint: "resource-\(kind.rawValue)",
                            reason: kind.demoReason,
                            stackTrace: kind.demoFrames,
                            resourceKind: kind,
                            date: session.end,
                            id: resourceRandom.uuid().uuidString,
                            deviceID: session.device.id,
                            installID: session.install.id,
                            launchID: session.launchID,
                            sessionID: session.id
                        )
                        .record
                    )
                )
            }
        }

        return records
    }
}

extension ResourceKind {
    fileprivate var demoName: String {
        switch self {
        case .cpu:
            "CPU Exception"
        case .diskWrite:
            "Disk Write Exception"
        }
    }

    fileprivate var demoReason: String {
        switch self {
        case .cpu:
            "92 s of CPU time in 180 s"
        case .diskWrite:
            "1024 MB written to disk"
        }
    }

    fileprivate var demoFrames: [String] {
        switch self {
        case .cpu:
            ["ImageCache.decodeAll()", "vImageConvert_ARGB8888toRGB888", "libdispatch.dylib"]
        case .diskWrite:
            ["Library.save()", "sqlite3_step", "pwrite"]
        }
    }
}
