//
// Copyright 2025 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

@MainActor
final class ActivityProvider: ObservableObject, AudienceProvider {
    @Published var result: ProviderResult<[ActivityPoint]>?

    init(_ result: ProviderResult<Output>? = nil) {
        self.result = result
    }

    func fetch(in database: AudienceReader) async throws -> [ActivityPoint] {
        let history = Date().trailingYear
        // Sessions compares the oldest of 30 visible days with the same day a week earlier.
        let start = history.upperBound.addingDay(-37)
        let recent = try await database.activity(in: start..<history.upperBound)

        guard recent.isEmpty else {
            return recent
        }

        // Home still shows the last reported MAU when the whole window is quiet.
        try Task.checkCancellation()
        let earlier = try await database.activity(in: history.lowerBound..<start)
        guard let latest = earlier.max(by: { $0.date < $1.date }) else {
            return []
        }
        return [latest]
    }
}
