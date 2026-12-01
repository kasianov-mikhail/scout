//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

struct DemoReleases {
    let samples: [DemoSample]

    init(scenario: DemoScenario, incidents: DemoIncidents) {
        let samples =
            Self.exits(scenario: scenario, crashes: incidents.crashes)
            + Self.performance(scenario: scenario, hangs: incidents.hangs)

        self.samples = samples
    }

    private static func exits(scenario: DemoScenario, crashes: [DemoIncidents.Point]) -> [DemoSample] {
        var random = scenario.random(stream: 0xE817_0DA7)

        let ended = scenario.sessions.map { session in
            DemoSample(
                name: ExitReason.metricName,
                category: random.exitReason().rawValue,
                version: session.version.version,
                source: .lifecycle,
                date: session.end
            )
        }

        let crashed = crashes.map { crash in
            DemoSample(
                name: ExitReason.metricName,
                category: ExitReason.badAccess.rawValue,
                version: crash.version,
                source: .lifecycle,
                date: crash.date
            )
        }

        return ended + crashed
    }

    private static func performance(scenario: DemoScenario, hangs: [DemoIncidents.Point]) -> [DemoSample] {
        var random = scenario.random(stream: 0x9E8F_0A11)
        var samples: [DemoSample] = []

        for session in scenario.sessions {
            let version = session.version.version
            let launch = random.double(in: 250...650) + Double(session.version.index % 5) * 40
            let memory = random.double(in: 120...420)

            samples.append(
                DemoSample(
                    name: PerformanceMetric.launchTime.rawValue,
                    category: String(Int(launch) / PerformanceMetric.launchStep * PerformanceMetric.launchStep),
                    version: version,
                    source: .lifecycle,
                    date: session.start
                )
            )
            samples.append(
                DemoSample(
                    name: PerformanceMetric.foregroundTime.rawValue,
                    version: version,
                    source: .lifecycle,
                    date: session.end,
                    value: session.end.timeIntervalSince(session.start).rounded()
                )
            )
            samples.append(
                DemoSample(
                    name: PerformanceMetric.peakMemory.rawValue,
                    category: String(Int(memory) / PerformanceMetric.memoryStep * PerformanceMetric.memoryStep),
                    version: version,
                    source: .lifecycle,
                    date: session.end
                )
            )
        }

        samples += hangs.map { hang in
            DemoSample(
                name: PerformanceMetric.hangTime.rawValue,
                version: hang.version,
                source: .lifecycle,
                date: hang.date,
                value: random.double(in: 250...2_500).rounded()
            )
        }

        return samples
    }
}

extension DemoRandom {
    fileprivate mutating func exitReason() -> ExitReason {
        switch double(in: 0...1) {
        case ..<0.004:
            .memoryLimit
        case ..<0.006:
            .watchdog
        case ..<0.35:
            .memoryPressure
        default:
            .normal
        }
    }
}
