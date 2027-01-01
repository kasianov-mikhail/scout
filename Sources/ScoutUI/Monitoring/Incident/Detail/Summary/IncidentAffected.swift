//
// Copyright 2027 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

struct IncidentAffected: Identifiable {
    static let titles = ["Devices", "OS versions", "App versions"]

    let title: String
    let segments: [Segment]
    let usesDeviceNames: Bool
    private let ambiguousNames: Set<String>

    init(title: String, segments: [Segment], usesDeviceNames: Bool = false) {
        self.title = title
        self.segments = segments
        self.usesDeviceNames = usesDeviceNames

        let names = usesDeviceNames ? segments.map { DeviceModel(identifier: $0.label).name } : []
        let grouped = Dictionary(grouping: names, by: { $0 })
        self.ambiguousNames = Set(grouped.filter { $0.value.count > 1 }.keys)
    }

    var id: String {
        title
    }

    var total: Int {
        segments.total
    }

    var summarySegments: [Segment] {
        let overflow = segments.dropFirst(4).reduce(0) { $0 + $1.count }
        guard overflow > 0 else {
            return segments
        }

        return Array(segments.prefix(4)) + [Segment(count: overflow, color: .gray, kind: .other)]
    }

    var subtitle: String {
        let units = usesDeviceNames ? (total == 1 ? "device" : "devices") : (total == 1 ? "session" : "sessions")
        let category = usesDeviceNames ? "model" : "version"
        let categories = segments.count == 1 ? category : "\(category)s"
        return "\(total) \(units) in \(segments.count) \(categories)"
    }

    func label(for segment: Segment, disambiguate: Bool = false) -> String {
        guard usesDeviceNames, segment.kind != .other else {
            return segment.label
        }

        let name = DeviceModel(identifier: segment.label).name
        return disambiguate && ambiguousNames.contains(name) ? "\(name) · \(segment.label)" : name
    }

    static func percentage(for segment: Segment, total: Int) -> String {
        (Double(segment.count) / Double(max(total, 1))).formatted(.percent.precision(.fractionLength(0)))
    }
}
