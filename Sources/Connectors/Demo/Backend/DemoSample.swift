//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

struct DemoSample {
    enum Source {
        case event, lifecycle, metric
    }

    let name: String
    let category: String?
    let version: String?
    let source: Source
    let date: Date
    let values: MetricSeriesQuery.Values
    let value: Double

    init(name: String, category: String? = nil, version: String? = nil, source: Source, date: Date, values: MetricSeriesQuery.Values = .int, value: Double = 1) {
        self.name = name
        self.category = category
        self.version = version
        self.source = source
        self.date = date
        self.values = values
        self.value = value
    }
}

extension DemoSample {
    func record(id: String) -> Record {
        let type =
            source == .lifecycle
            ? DailyMetricEntry.recordType
            : values == .int ? IntMetricsEntry.recordType : DoubleMetricsEntry.recordType

        var record = Record(recordType: type, recordID: id)
        record["name"] = name
        record["category"] = category
        record["date"] = date
        record["app_version"] = version

        if source == .lifecycle {
            record["date_start"] = date.startOfDay
        }
        if values == .int {
            record["value"] = Int64(value.rounded())
        } else {
            record["value"] = value
        }

        return record
    }

    init?(record: Record) {
        guard let date = record.demoDate else {
            return nil
        }

        let name: String? = record["name"]
        let category: String? = record["category"]
        let version: String? = record["app_version"]

        switch record.recordType {
        case EventEntry.recordType:
            guard let name else {
                return nil
            }
            self.init(name: name, source: .event, date: date)

        case FirstSeenEntry.recordType:
            guard let name else {
                return nil
            }
            self.init(
                name: name,
                version: version,
                source: .lifecycle,
                date: date
            )

        case DailyMetricEntry.recordType, IntMetricsEntry.recordType, DoubleMetricsEntry.recordType:
            guard let name, let value = (record["value"] as Double?) ?? (record["value"] as Int64?).map(Double.init) else {
                return nil
            }

            let source: Source = record.recordType == DailyMetricEntry.recordType ? .lifecycle : .metric
            let values: MetricSeriesQuery.Values = record.recordType == DoubleMetricsEntry.recordType ? .double : .int

            self.init(
                name: name,
                category: category,
                version: version,
                source: source,
                date: date,
                values: values,
                value: value
            )

        case SessionEntry.recordType, ScreenEntry.recordType, ConditionEntry.recordType, CrashEntry.recordType, HangEntry.recordType, ResourceEntry.recordType:
            self.init(
                name: record.recordType,
                category: category,
                version: version,
                source: .lifecycle,
                date: date
            )

        default:
            return nil
        }
    }
}
