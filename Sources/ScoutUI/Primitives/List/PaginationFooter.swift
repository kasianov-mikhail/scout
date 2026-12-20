//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct PaginationFooter<Loading: View>: View {
    @ViewBuilder let loading: () -> Loading
    let action: () async -> Bool

    @State private var page = 0
    @State private var hasFailed = false

    var body: some View {
        content
            .frame(minHeight: 68)
            .frame(maxWidth: .infinity)
    }

    @ViewBuilder private var content: some View {
        if hasFailed {
            ErrorRow(description: "Couldn't load more", retry: load)
        } else {
            loading()
                .task(id: page) {
                    await load()
                }
        }
    }

    private func load() async {
        if await action() {
            hasFailed = false
            page += 1
        } else {
            hasFailed = true
        }
    }
}

extension PaginationFooter where Loading == RingIndicator {
    init(action: @escaping () async -> Bool) {
        self.init(loading: { RingIndicator(size: 22) }, action: action)
    }
}

#Preview("Loading") {
    ScrollView {
        LazyVStack(alignment: .leading, spacing: 0) {
            PaginationFooter {
                try? await Task.sleep(for: .seconds(60))
                return true
            }
        }
        .padding(.horizontal, .spaceGutter)
    }
    .scrollIndicators(.hidden)
}

#Preview("Failed") {
    ScrollView {
        LazyVStack(alignment: .leading, spacing: 0) {
            PaginationFooter { false }
        }
        .padding(.horizontal, .spaceGutter)
    }
    .scrollIndicators(.hidden)
}
