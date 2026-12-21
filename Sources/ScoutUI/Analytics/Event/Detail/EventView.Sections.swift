//
// Copyright 2025 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

extension EventView {
    struct TimelineRow: View {
        let event: Event
        let deviceID: UUID

        var body: some View {
            NavigationLink {
                Timeline(deviceID: deviceID, focus: TimelineFocus(event: event))
            } label: {
                SectionLinkLabel(title: "Show in timeline")
            }
            .buttonStyle(.solid)
        }
    }
}
