//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import ScoutDB

extension CatalogEntry {
    static let metricSeriesKey = "series_key"

    static let intMetric = metric(entity: IntMetricsEntry.recordType, valueType: .int)
    static let doubleMetric = metric(entity: DoubleMetricsEntry.recordType, valueType: .double)

    static func encodeSeriesKey(category: String, name: String) -> String {
        category.escaped + "|" + name.escaped
    }

    static func decodeSeriesKey(_ key: String) -> (category: String, name: String)? {
        var isEscaped = false
        var index = key.startIndex
        while index < key.endIndex {
            let character = key[index]
            if isEscaped {
                isEscaped = false
            } else if character == "\\" {
                isEscaped = true
            } else if character == "|" {
                return (String(key[..<index]).unescaped, String(key[key.index(after: index)...]).unescaped)
            }
            index = key.index(after: index)
        }
        return nil
    }

    private static func metric(entity: String, valueType: FieldType) -> CatalogEntry {
        let isInteger = entity == IntMetricsEntry.recordType
        let versionFields: [Field] = [
            .init(name: "app_version", type: .string),
            .init(name: lifecycleKey, type: .string),
        ]

        return CatalogEntry(
            entity: entity,
            fields: [
                .init(name: "name", type: .text),
                .init(name: "category", type: .string),
                .init(name: "session_id", type: .string),
                .init(name: metricSeriesKey, type: .string),
                .init(name: "value", type: valueType),
                .init(name: "date", type: .timestamp),
            ] + (isInteger ? versionFields : []),
            aggregates: [
                .sum("value", by: metricSeriesKey, at: "date"),
                .max("value", by: metricSeriesKey, at: "date"),
            ] + (isInteger ? [.sum("value", by: lifecycleKey, at: "date")] : []),
            derive: seriesKey
        )
    }

    private static func seriesKey(for record: Record) -> [String: ScoutDB.RecordValue] {
        let category: String? = record["category"]
        let name: String? = record["name"]
        let key = encodeSeriesKey(category: category ?? "", name: name ?? "")

        var fields: [String: ScoutDB.RecordValue] = [metricSeriesKey: .string(key)]
        if record.recordType == IntMetricsEntry.recordType {
            fields.merge(metricLifecycleKey(for: record)) { current, _ in current }
        }
        return fields
    }

    static let dailyMetric = CatalogEntry(
        entity: DailyMetricEntry.recordType,
        fields: [
            .init(name: "name", type: .string),
            .init(name: "category", type: .string),
            .init(name: "value", type: .int),
            .init(name: "app_version", type: .string),
            .init(name: "date", type: .timestamp),
            .init(name: "date_start", type: .timestamp),
            .init(name: lifecycleKey, type: .string),
        ],
        aggregates: [.sum("value", by: lifecycleKey, at: "date")],
        derive: metricLifecycleKey
    )
}

extension String {
    var escaped: String {
        replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "|", with: "\\|")
    }

    var unescaped: String {
        var result = ""
        var isEscaped = false
        for character in self {
            if isEscaped {
                if character != "\\" && character != "|" {
                    result.append("\\")
                }
                result.append(character)
                isEscaped = false
            } else if character == "\\" {
                isEscaped = true
            } else {
                result.append(character)
            }
        }
        if isEscaped {
            result.append("\\")
        }
        return result
    }
}
