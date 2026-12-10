//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import SwiftUI

struct ICloudUnavailableView<Actions: View>: View {
    let container: String
    @ViewBuilder let actions: () -> Actions

    var body: some View {
        ErrorCodeScreen(
            code: "6",
            cloud: true,
            title: "iCloud Is Unavailable",
            message: "CloudKit can't take requests right now. Events stay on the devices and upload later.",
            endpoint: container,
            actions: actions
        )
    }
}

#Preview("iCloud Unavailable") {
    NavigationStack {
        ICloudUnavailableView(container: "iCloud.com.northwind.shop") {
            Button {
            } label: {
                Text(verbatim: "Retry")
            }
            .buttonStyle(ErrorActionButtonStyle(role: .primary))
        }
    }
}
