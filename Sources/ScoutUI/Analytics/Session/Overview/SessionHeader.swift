//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct SessionHeader: View {
    let info: SessionInfo

    var body: some View {
        VStack(spacing: 0) {
            Section {
                summary
            }

            Separator()
                .padding(.horizontal, .spaceGutter)

            Section {
                chips
            }
        }
    }

    @ViewBuilder
    private var summary: some View {
        if let duration = info.duration, let detail = info.detail {
            (Text(verbatim: duration).font(.sansRowStrong) + Text(verbatim: " · \(detail)"))
                .font(.sansRow)
        } else if let text = info.summary {
            Text(verbatim: text)
                .font(.sansRow)
        }
    }

    private var chips: some View {
        FlowLayout(spacing: .space6) {
            if let model = info.model.map(DeviceModel.init) {
                OutlineChip(text: model.name)
            }
            if let osVersion = info.osVersion {
                OutlineChip(text: osVersion)
            }
            if let locale = info.locale {
                OutlineChip(text: locale, monospaced: true)
            }
            if let version = info.version {
                OutlineChip(text: version, monospaced: true)
            }
            if let channel = info.channel {
                OutlineChip(text: channel)
            }
        }
    }
}

#Preview {
    SessionHeader(info: .sample)
        .padding(.vertical)
}
