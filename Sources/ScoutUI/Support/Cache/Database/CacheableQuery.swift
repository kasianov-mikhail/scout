//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout

protocol CacheableQuery: SeriesQuery {
    var fingerprint: String { get }
}

extension CacheableQuery {
    fileprivate func key(_ kind: String, _ fields: [String?]) -> String {
        let dimensions = fields.map { field in
            field.map { "\($0.utf8.count):\($0)" } ?? "-"
        }
        return "\(kind)|\(bucket.rawValue)|" + dimensions.joined()
    }
}

extension EventSeriesQuery: CacheableQuery {
    var fingerprint: String {
        key("event", [name])
    }
}

extension EventSeriesBatchQuery: CacheableQuery {
    var fingerprint: String {
        key("events", names.sorted())
    }
}

extension LifecycleSeriesQuery: CacheableQuery {
    var fingerprint: String {
        key("lifecycle", [name, byVersion ? "version" : nil])
    }
}

extension MetricSeriesQuery: CacheableQuery {
    var fingerprint: String {
        key("metric", [name, category, values?.rawValue, reduce.rawValue])
    }
}

extension MetricDistributionQuery: CacheableQuery {
    var fingerprint: String {
        key("distribution", [name] + categories)
    }
}
