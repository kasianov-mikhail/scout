//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

struct HTTPDatabaseError: LocalizedError {
    let status: Int
    let reason: String?

    var errorDescription: String? {
        "Scout server returned \(status)\(reason.map { ": \($0)" } ?? "")"
    }
}
