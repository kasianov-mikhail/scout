//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

extension IntMetricsEntry: RecordEncodable {
    static package let recordType = "IntMetric"
}

extension DoubleMetricsEntry: RecordEncodable {
    static package let recordType = "DoubleMetric"
}

extension MetricsValued where Self: RecordEncodable, Value: RecordValueConvertible {
    package var record: Record {
        var record = sessionRecord(type: Self.recordType, id: objectID.uriRepresentation().absoluteString)

        record["name"] = name
        record["category"] = telemetry
        record["value"] = value

        return record
    }
}
