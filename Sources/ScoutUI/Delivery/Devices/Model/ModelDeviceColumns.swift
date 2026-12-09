//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct ModelDeviceColumns<LastSeen: View, Sessions: View, OS: View, Crashes: View>: View {
    @ViewBuilder let lastSeen: () -> LastSeen
    @ViewBuilder let sessions: () -> Sessions
    @ViewBuilder let os: () -> OS
    @ViewBuilder let crashes: () -> Crashes

    var body: some View {
        HStack(spacing: .space8) {
            lastSeen()
                .frame(width: 84, alignment: .leading)

            sessions()
                .frame(maxWidth: .infinity, alignment: .leading)

            os()
                .frame(width: 44, alignment: .leading)

            crashes()
                .frame(width: 56, alignment: .trailing)
        }
    }
}

struct ModelDeviceHeader: View {
    var isLoading = false

    var body: some View {
        ModelDeviceColumns {
            ColumnHeader(title: "LAST SEEN ↓", color: isLoading ? .fillLevel : .textLink)
        } sessions: {
            ColumnHeader(title: "SESSIONS")
        } os: {
            ColumnHeader(title: "OS")
        } crashes: {
            ColumnHeader(title: "CRASHES")
        }
        .columnHeaderStyle(topPadding: 12)
    }
}
