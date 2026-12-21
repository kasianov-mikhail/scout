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
                Text(verbatim: "Show in timeline")
                    .font(.sansRowStrong)
                    .foregroundStyle(Color.textLink)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(height: .rowSubtitle)
                    .contentShape(.rect)
            }
            .buttonStyle(.solid)
        }
    }
}
