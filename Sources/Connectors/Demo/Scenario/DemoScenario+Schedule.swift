//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

private let models = [
    ("iPhone 17 Pro", "iOS 26.0.1"),
    ("iPhone 16", "iOS 26.0"),
    ("iPhone 17 Pro", "iOS 26.0.1"),
    ("iPhone 17 Pro Max", "iOS 26.0.1"),
    ("iPhone 16", "iOS 26.0"),
    ("iPhone Air", "iOS 26.0.1"),
    ("iPhone 17 Pro", "iOS 26.0"),
    ("iPhone 15 Pro", "iOS 18.6.2"),
    ("iPhone 17 Pro Max", "iOS 26.0"),
    ("iPad Pro", "iPadOS 26.0"),
]

private let locales = ["en_US", "en_GB", "de_DE", "fr_FR", "ja_JP", "es_ES"]
private let channels = ["AppStore", "AppStore", "AppStore", "TestFlight"]

extension DemoScenario {
    init(day: Date, layer: Int, story: DemoStory? = nil) {
        self.day = day
        self.layer = layer
        self.story = story
        var random = DemoRandom(seed: day.demoSeed(layer: layer, stream: 0x5C0_17_DE_A11))

        let weekday = Calendar.utc.component(.weekday, from: day)
        let count = weekday == 1 || weekday == 7 ? 5 : 8
        var installs: [InstallInfo] = []
        var sessions: [SessionInfo] = []

        for index in 0..<count {
            let model = models[random.int(in: 0...(models.count - 1))]
            let install = InstallInfo(
                id: random.uuid(),
                device: DeviceInfo(id: random.uuid(), model: model.0, os: model.1),
                date: day.addingTimeInterval(Double(index * 3 * 3600 + random.int(in: 0...1200))),
                locale: locales[index % locales.count],
                channel: channels[index % channels.count]
            )
            installs.append(install)

            let returns = RetentionCohort.dayOffsets.dropFirst().enumerated().compactMap { index, offset in
                random.double(in: 0...1) < 0.84 - Double(index) * 0.13 ? offset : nil
            }
            let upgradeDelay = random.int(in: 0...14)
            let firstVersion = install.date.demoAppVersion

            for offset in [0] + returns {
                let visit = day.addingDay(offset)
                let adopted = visit.addingDay(-upgradeDelay).demoAppVersion
                let version = adopted.index < firstVersion.index ? firstVersion : adopted
                let hours = [0, 7, 9, 12, 14, 17, 18, 19, 20, 21, 22]

                var starts: [Date] = []
                for index in 0..<random.int(in: 1...3) {
                    let date = visit.addingTimeInterval(Double(hours[random.int(in: 0...(hours.count - 1))] * 3600 + index * 900 + random.int(in: 0...240)))
                    starts.append(offset == 0 ? max(date, install.date.addingTimeInterval(30)) : date)
                }

                var previousEnd = visit
                for date in starts.sorted() {
                    let start = max(date, previousEnd.addingTimeInterval(10))
                    let end = start.addingTimeInterval(Double(random.int(in: 45...480)))

                    sessions.append(
                        SessionInfo(
                            id: random.uuid(),
                            install: install,
                            launchID: random.uuid(),
                            start: start,
                            end: end,
                            version: version
                        )
                    )
                    previousEnd = end
                }
            }
        }

        self.installs = installs
        self.sessions = sessions.sorted { $0.start < $1.start }
    }

    var crashSession: SessionInfo? {
        guard story != .calmDay, story == .badRelease || day.isDemoCrashDay else {
            return nil
        }
        return sessions.first { $0.start.startOfDay == day }
    }
}
