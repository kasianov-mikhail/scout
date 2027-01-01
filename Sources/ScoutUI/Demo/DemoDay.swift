//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import DemoConnector
import Foundation

struct DemoDay {
    enum Tone {
        case danger
        case outage
    }

    struct Highlight {
        let range: ClosedRange<Int>
        let tone: Tone
    }

    let story: DemoStory
    let title: String
    let detail: String
    let bars: [CGFloat]
    let highlight: Highlight?
}
