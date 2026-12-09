//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

package func isDemoDatabase(_ database: DatabaseReader) -> Bool {
    database is DemoDatabase
}

struct DemoDatabase: DatabaseWriter, Sendable {
    let records: [Record]
    let samples: [DemoSample]
    let activityPoints: [ActivityPoint]
    let retention: DemoRetention

    init(now: Date, startingAt: Date? = nil, story: DemoStory? = nil) {
        let origin = min(startingAt ?? now.addingYear(-1), now).startOfDay
        let range = origin..<now
        let records = generateDemoRecords(in: range, layer: 1, startingAt: origin, story: story)
        self.init(records: records, in: range, now: now)
    }

    init(records: [Record], in range: Range<Date>, now: Date) {
        self.records = records
        self.samples = records.compactMap(DemoSample.init(record:))
        self.activityPoints = DemoActivity(records: records, in: range).points
        self.retention = DemoRetention(records: records, now: now)
    }

    func write(record: Record) async throws {}
    func write(records: [Record]) async throws {}
}
