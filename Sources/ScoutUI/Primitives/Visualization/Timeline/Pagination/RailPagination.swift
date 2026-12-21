//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct RailPagination: View {
    @ObservedObject var lane: RailLane
    @Binding var result: Result<Rail, Error>?

    @Environment(\.database) var database
    @Environment(\.scrollViewport) var viewport
    @Environment(\.isScrollSettled) var isSettled

    var body: some View {
        if lane.isLoading {
            RingIndicator(size: 22).frame(height: 68).frame(maxWidth: .infinity)
        } else if !lane.pendingInstalls.isEmpty {
            GeometryReader { geo in
                let visible = isSettled && viewport.intersects(geo.frame(in: .global))

                Color.clear
                    .onAppear { loadIfVisible(visible) }
                    .onChange(of: visible) { loadIfVisible($0) }
            }
            .frame(height: 68)
        }
    }

    private func loadIfVisible(_ visible: Bool) {
        guard visible, !lane.isLoading else {
            return
        }

        lane.isLoading = true
        Task { await loadMore() }
    }

    private func loadMore() async {
        guard case .success = result else {
            lane.isLoading = false
            return
        }

        do {
            let (sessions, events) = try await lane.loadMore(in: database)
            guard case .success(let rail) = result else {
                return
            }
            result = .success(rail.merged(sessions: sessions, events: events))
        } catch is CancellationError {
            lane.isLoading = false
        } catch {
            result = .failure(error)
        }
    }
}
