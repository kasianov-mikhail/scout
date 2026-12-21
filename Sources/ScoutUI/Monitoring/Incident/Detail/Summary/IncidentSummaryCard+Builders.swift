//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

extension IncidentOccurrencesProvider {
    func comparison(for group: IncidentGroup<Element>) -> IncidentComparison<Element> {
        IncidentComparison(records: group.records, previous: cursor == nil && !group.isPartial ? previousRecords : [], range: range, now: now)
    }
}

struct IncidentComparison<Element: Incident> {
    private let records: [Element]
    private let previous: [Element]
    private let buckets: [[Int]]

    init(records: [Element], previous: [Element], range: IncidentRange, now: Date) {
        self.records = records
        self.previous = previous

        let slices = range.slices(now: now)
        var buckets = [[Int]](repeating: [], count: slices.count)
        for (index, record) in records.enumerated() {
            guard let date = record.date, let bucket = slices.firstIndex(where: { $0.contains(date) }) else {
                continue
            }
            buckets[bucket].append(index)
        }

        self.buckets = buckets
    }

    func occurrences(value: String) -> IncidentSummaryCard {
        let bars = buckets.map { Double($0.count) }
        let change = Self.percentChange(current: Double(records.count), previous: Double(previous.count))
        return IncidentSummaryCard(title: Element.kind.occurrencesTitle, value: value, change: change, bars: bars)
    }

    func devices(value: String) -> IncidentSummaryCard {
        let current = Set(records.compactMap(\.deviceID))
        let before = Set(previous.compactMap(\.deviceID))
        let bars = buckets.map { indices in
            Double(Set(indices.compactMap { records[$0].deviceID }).count)
        }

        return IncidentSummaryCard(title: "DEVICES", value: value, change: Self.percentChange(current: Double(current.count), previous: Double(before.count)), bars: bars)
    }

    func longest() -> IncidentSummaryCard where Element == Hang {
        let bars = buckets.map { indices in
            indices.reduce(0.0) { max($0, records[$1].duration) }
        }

        let peak = records.map(\.duration).max() ?? 0
        let before = previous.map(\.duration).max() ?? 0
        return IncidentSummaryCard(title: "LONGEST", value: peak.duration, change: Self.durationChange(current: peak, previous: before), bars: bars)
    }

    func peak() -> IncidentSummaryCard where Element == ResourceException {
        let amounts = records.map { ResourceAmount(reason: $0.reason) }
        let bars = buckets.map { indices in
            indices.reduce(0.0) { max($0, amounts[$1]?.value ?? 0) }
        }

        let maximum = amounts.lazy.compactMap { $0 }.max { $0.value < $1.value }
        let before = previous.compactMap { ResourceAmount(reason: $0.reason) }.map(\.value).max() ?? 0
        let peak = maximum ?? ResourceAmount(value: 0, unit: "")
        let kind = records.compactMap(\.resourceKind).first
        return IncidentSummaryCard(title: kind?.peakTitle ?? "PEAK", value: peak.text, change: Self.amountChange(peak: peak, previous: before), bars: bars)
    }
}

extension IncidentComparison {
    private static func percentChange(current: Double, previous: Double) -> String? {
        guard previous > 0 else {
            return nil
        }
        let percent = ((current - previous) / previous * 100).rounded()
        guard percent != 0 else {
            return nil
        }
        return percent > 0 ? "+\(Int(percent))%" : "−\(Int(-percent))%"
    }

    private static func durationChange(current: Double, previous: Double) -> String? {
        guard previous > 0, current != previous else {
            return nil
        }
        let delta = current - previous
        return delta > 0 ? "+\(delta.duration)" : "−\((-delta).duration)"
    }

    private static func amountChange(peak: ResourceAmount, previous: Double) -> String? {
        guard previous > 0, peak.value != previous else {
            return nil
        }
        let delta = peak.value - previous
        let amount = ResourceAmount(value: abs(delta), unit: peak.unit)
        return delta > 0 ? "+\(amount.text)" : "−\(amount.text)"
    }
}
