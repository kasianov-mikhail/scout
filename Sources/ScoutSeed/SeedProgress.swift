//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Darwin
import Foundation
import Scout

final class SeedProgress {
    private let terminal = isatty(STDOUT_FILENO) == 1
    private var lineOpen = false
    private var confirmed = 0

    func wrote(_ count: Int) {
        confirmed += count
    }

    func update(state: SeedState, layer: Int, target: Date, catchUpFrom: Date?) {
        let from = catchUpFrom ?? state.origin
        let through = state.layers[layer].through
        let duration = target.timeIntervalSince(from)
        let percentage = Int(min(1, max(0, duration > 0 ? through.timeIntervalSince(from) / duration : 1)) * 100)
        let phase = catchUpFrom == nil ? "Layer \(layer + 1)" : "Catch-up, layer \(layer + 1) of \(state.layers.filter(\.completed).count)"
        let output = "\(phase) | \(from.seedLabel) to \(target.seedLabel) | \(percentage)% | \(confirmed) records confirmed"
        if terminal {
            FileHandle.standardOutput.write(Data("\r\u{001B}[2K\(output)".utf8))
            lineOpen = true
        } else {
            print(output)
        }
    }

    func message(_ text: String) {
        if lineOpen {
            FileHandle.standardOutput.write(Data("\n".utf8))
            lineOpen = false
        }
        print(text)
    }
}

extension Date {
    var seedLabel: String {
        ISO8601DateFormatter().string(from: self)
    }
}
