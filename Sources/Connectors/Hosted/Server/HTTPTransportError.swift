//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

/// A thrown `URLError` reaches Scout as a bridged `NSError`, which `as any TransientFailure` does not match.
struct HTTPTransportError: LocalizedError, CustomNSError {
    let error: URLError

    var errorDescription: String? {
        error.localizedDescription
    }

    var errorUserInfo: [String: Any] {
        [NSLocalizedDescriptionKey: error.localizedDescription, NSUnderlyingErrorKey: error as NSError]
    }
}
