//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

extension RecordReader {
    func deviceModel(for id: UUID?) async -> String? {
        guard let id else {
            return nil
        }
        let device = try? await lookup(recordName: id.uuidString, fields: ["model"])
        return device?["model"]
    }
}
