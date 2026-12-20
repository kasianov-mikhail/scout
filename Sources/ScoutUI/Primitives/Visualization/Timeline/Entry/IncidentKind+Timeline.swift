//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

extension IncidentKind {
    var timelineSymbol: String {
        switch self {
        case .crash:
            "exclamationmark"
        case .hang:
            "hourglass"
        case .resource:
            "speedometer"
        }
    }
}
