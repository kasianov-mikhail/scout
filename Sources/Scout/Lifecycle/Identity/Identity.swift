//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

struct Identity: Sendable {
    let install: UUID
    let launch: UUID
    let device: UUID
    let session: Protected<UUID>
    let foreground: Protected<Bool>
}
