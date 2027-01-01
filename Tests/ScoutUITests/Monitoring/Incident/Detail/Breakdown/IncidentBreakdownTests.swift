//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import Testing

@testable import ScoutUI

@Suite("IncidentBreakdown")
struct IncidentBreakdownTests {
    @Test("Counts occurrences per label")
    func countsPerLabel() {
        let segments = IncidentBreakdown.segments(from: ["A", "A", "B"])

        #expect(Set(segments.map(\.label)) == ["A", "B"])
        #expect(segments.first { $0.label == "A" }?.count == 2)
        #expect(segments.first { $0.label == "B" }?.count == 1)
    }

    @Test("Orders segments by count descending")
    func ordersByCount() {
        let segments = IncidentBreakdown.segments(from: ["C", "A", "A", "B", "B", "B"])

        #expect(segments.map(\.label) == ["B", "A", "C"])
    }

    @Test("Buckets everything past the top cutoff into Other")
    func bucketsIntoOther() {
        let labels =
            Array(repeating: "A", count: 5) + Array(repeating: "B", count: 4) + Array(repeating: "C", count: 3)
            + Array(repeating: "D", count: 2)
            + Array(repeating: "E", count: 1)
        let segments = IncidentBreakdown.segments(from: labels)
        let category = IncidentAffected(title: "Versions", segments: segments)

        #expect(segments.map(\.label) == ["A", "B", "C", "D", "E"])
        #expect(category.summarySegments.map(\.label) == ["A", "B", "C", "D", "Other"])
        #expect(category.summarySegments.last?.count == 1)
        #expect(category.summarySegments.total == category.total)
    }

    @Test("Omits Other when everything fits within the top cutoff")
    func omitsOtherWhenNothingRemains() {
        let segments = IncidentAffected(title: "Versions", segments: IncidentBreakdown.segments(from: ["A", "B"]))

        #expect(segments.summarySegments.map(\.label) == ["A", "B"])
    }

    @Test("Returns no segments for empty input")
    func emptyInput() {
        #expect(IncidentBreakdown.segments(from: []).isEmpty)
    }

    @Test("Devices with the same model name have distinct detail labels")
    func disambiguatesModels() {
        let segments = IncidentBreakdown.segments(from: ["iPad13,1", "iPad13,2"])
        let category = IncidentAffected(title: "Devices", segments: segments, usesDeviceNames: true)

        #expect(Set(segments.map { category.label(for: $0) }).count == 1)
        #expect(Set(segments.map { category.label(for: $0, disambiguate: true) }).count == 2)
    }

    @Test("The subtitle distinguishes labeled sessions from the group population")
    func qualifiesPartialCoverage() {
        let segments = IncidentBreakdown.segments(from: ["iOS 26.0"])
        let category = IncidentAffected(title: "OS versions", segments: segments, population: 3)

        #expect(category.subtitle == "1 of 3 sessions in 1 version")
    }
}
