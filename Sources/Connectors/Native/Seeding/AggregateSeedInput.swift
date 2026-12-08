//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

#if SCOUT_AGGREGATE_SEED
    import DemoConnector
    import Foundation
    import Scout
    import ScoutDB

    @_spi(AggregateSeeding)
    public struct AggregateSeedInput {
        public struct PreparedEntry {
            public let entity: String
            public let isCrash: Bool
            public let definitions: [AggregateSeedDefinition]
            public let rows: [[String: ScoutDB.RecordValue]]
        }

        let records: [Record]

        public var count: Int { records.count }

        public init(in range: Range<Date>, startingAt origin: Date) {
            records = generateDemoRecords(in: range, layer: 1, startingAt: origin)
        }

        private init(records: [Record]) {
            self.records = records
        }

        public subscript(bounds: Range<Int>) -> Self {
            Self(records: Array(records[bounds]))
        }

        /// Preserves catalog and record order for Dataset checkpoint replay.
        public var preparedEntries: some Sequence<PreparedEntry> {
            let byEntity = Dictionary(grouping: records, by: \.recordType)

            return CatalogEntry.entries.lazy.map { entry in
                let rows = (byEntity[entry.entity] ?? []).map { record in
                    record.storeValues.merging(entry.derive(record)) { _, derived in derived }
                }

                return PreparedEntry(
                    entity: entry.entity,
                    isCrash: entry.entity == CrashEntry.recordType,
                    definitions: entry.aggregates.map(AggregateSeedDefinition.init),
                    rows: rows
                )
            }
        }

        public static func scopedDeviceKey(_ device: String, matching template: String) -> String {
            SystemScopedKey(value: device, system: SystemScopedKey(key: template)?.system).key
        }

        public func averageDailyDevices(in range: Range<Date>) -> Double {
            var days: [Date: Set<String>] = [:]

            for record in records where record.recordType == "Session" {
                if let date: Date = record["start_date"], range.contains(date), let device: String = record["device_id"] {
                    days[date.startOfDay, default: []].insert(device)
                }
            }

            return max(1, Double(days.values.reduce(0) { $0 + $1.count }) / Double(max(1, days.count)))
        }
    }
#endif
