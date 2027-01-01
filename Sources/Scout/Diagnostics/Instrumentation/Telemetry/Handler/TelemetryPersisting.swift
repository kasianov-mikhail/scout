//
// Copyright 2025 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

protocol TelemetryPersisting {
    var label: String { get }
    var runtime: Runtime { get }
}
