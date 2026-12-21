//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

@MainActor
final class DevicesProvider: ObservableObject, DeviceProvider {
    @Published var result: ProviderResult<[Date: Int]>?

    init(_ result: ProviderResult<Output>? = nil) {
        self.result = result
    }

    nonisolated func fetch(in database: DeviceReader) async throws -> [Date: Int] {
        let dates = try await database.lastSeenByDevice(in: ActiveUsers.range)

        return dates.reduce(into: [:]) { counts, entry in
            guard UUID(uuidString: entry.key) != nil else {
                return
            }
            counts[entry.value.startOfDay, default: 0] += 1
        }
    }
}
