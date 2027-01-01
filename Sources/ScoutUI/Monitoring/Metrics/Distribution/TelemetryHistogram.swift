//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import Scout

protocol TelemetryHistogram: QuantileHistogram {
    static var telemetry: Telemetry.Export { get }
    static var categories: [String] { get }
}
