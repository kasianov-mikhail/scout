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
