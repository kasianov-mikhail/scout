//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

struct DemoScenario {
    struct AppVersion {
        let index: Int
        let version: String
        let build: String
    }

    struct DeviceInfo {
        let id: UUID
        let model: String
        let os: String
    }

    let day: Date
    let layer: Int
    let story: DemoStory?
    let installs: [InstallInfo]
    let sessions: [SessionInfo]

    func random(stream: UInt64) -> DemoRandom {
        DemoRandom(seed: day.demoSeed(layer: layer, stream: stream))
    }
}
