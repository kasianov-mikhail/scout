//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

enum DemoCorpus {
    static let shared = Corpus(now: Date())

    struct Corpus {
        var records: [Record]
        var samples: [DemoSample]
        var activity: [ActivityPoint]
        var retention: DemoRetention
    }
}

extension DemoCorpus.Corpus {
    init(now: Date) {
        let origin = now.addingYear(-1).startOfDay
        let records = DemoGenerator.records(in: origin..<now, layer: 1, startingAt: origin)
        let activity = DemoActivity(records: records, in: origin..<now)

        self.init(
            records: records,
            samples: records.compactMap(DemoSample.init(record:)),
            activity: activity.points,
            retention: DemoRetention(records: records, now: now)
        )
    }
}
