//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

extension Record {
    var stackTrace: [String] {
        guard let data: Data = self["stack_trace"] else {
            return []
        }
        return (try? JSONDecoder().decode([String].self, from: data)) ?? []
    }

    mutating func encodeStackTrace(_ frames: [String]) {
        do {
            self["stack_trace"] = try JSONEncoder().encode(frames)
        } catch {
            print("Failed to encode the stack trace: \(error)")
        }
    }
}
