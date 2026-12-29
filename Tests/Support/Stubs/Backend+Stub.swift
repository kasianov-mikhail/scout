//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

@testable import Scout

/// A minimal backend identified by `id` for testing set membership without real delivery.
func makeBackend(id: String, checkAccess: AccessCheck? = nil) -> Backend {
    Backend(
        id: id,
        database: InMemoryDatabase(),
        displayName: id,
        engine: .cloudKit,
        checkAccess: checkAccess
    )
}
