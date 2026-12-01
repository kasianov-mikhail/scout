//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import Testing

@testable import ScoutSeed

@Suite struct SeedStateTests {
    @Test func catchUpPrecedesAnUnfinishedDensityLayer() throws {
        let end = Date(timeIntervalSince1970: 1_767_146_400).startOfHour
        var state = SeedState(end: end)
        state.layers[0] = .init(through: end, completed: true)
        let nextLayer = state.next(until: end, catchUpOnly: false)
        let next = try #require(nextLayer)
        #expect(next == 1)
        state.layers[next].slice?.offset = 23

        let later = end.addingTimeInterval(9 * 3600)
        let catchUpLayer = state.next(until: later, catchUpOnly: true)
        let catchUp = try #require(catchUpLayer)
        #expect(catchUp == 0)
        #expect(state.layers[0].slice?.start == end)
        #expect(state.layers[0].slice?.end == later)
        state.finishSlice(at: catchUp)
        let caughtUp = state.next(until: later, catchUpOnly: true)
        #expect(caughtUp == nil)
        let resumed = state.next(until: later, catchUpOnly: false)
        #expect(resumed == 1)
        #expect(state.layers[1].slice?.offset == 23)
    }

    @Test func lastSliceEndsAtClosedHour() throws {
        let end = Date(timeIntervalSince1970: 1_767_146_400).startOfHour
        var state = SeedState(end: end)
        state.layers[0].through = end.addingTimeInterval(-3600)
        let layerLayer = state.next(until: end, catchUpOnly: false)
        let layer = try #require(layerLayer)
        #expect(state.layers[layer].slice?.end == end)
        state.finishSlice(at: layer)
        #expect(state.layers[layer].completed)
        let caughtUp = state.next(until: end, catchUpOnly: true)
        #expect(caughtUp == nil)
    }
}
