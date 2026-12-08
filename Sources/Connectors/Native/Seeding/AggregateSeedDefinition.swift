//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

#if SCOUT_AGGREGATE_SEED
    import ScoutDB

    @_spi(AggregateSeeding)
    public struct AggregateSeedDefinition {
        public let field: String?
        public let metric: Metric
        public let group: String
        public let date: String
        public let parts: Int

        public var isScopedDevice: Bool {
            group == CatalogEntry.deviceSystem
        }

        public var name: String {
            let prefix = field.map { "\(metric == .max ? "max" : "sum")_\($0)_" } ?? ""
            return prefix + "by_\(group)_at_\(date)"
        }
    }

    extension AggregateSeedDefinition {
        init(_ aggregate: CatalogEntry.Aggregate) {
            switch aggregate {
            case .count(let group, let date, let parts):
                self.init(
                    field: nil,
                    metric: .sum,
                    group: group,
                    date: date,
                    parts: parts ?? 1
                )
            case .sum(let field, let group, let date):
                self.init(
                    field: field,
                    metric: .sum,
                    group: group,
                    date: date,
                    parts: 1
                )
            case .max(let field, let group, let date):
                self.init(
                    field: field,
                    metric: .max,
                    group: group,
                    date: date,
                    parts: 1
                )
            }
        }
    }
#endif
