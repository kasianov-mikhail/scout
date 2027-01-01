//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import Foundation

struct ResolvedLabels {
    private var labels: [UUID: String] = [:]
    private var resolved: Set<UUID> = []

    func missing(ids: [UUID]) -> [UUID] {
        Array(Set(ids).subtracting(resolved))
    }

    mutating func resolve(id: UUID, label: String?) {
        resolved.insert(id)
        labels[id] = labels[id] ?? label
    }

    mutating func merge(found: ResolvedLabels) {
        labels.merge(found.labels) { _, new in new }
        resolved.formUnion(found.resolved)
    }

    func labels(ids: [UUID]) -> [UUID: String] {
        let wanted = Set(ids)
        return labels.filter { wanted.contains($0.key) }
    }
}
