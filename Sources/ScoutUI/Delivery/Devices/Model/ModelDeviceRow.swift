//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct ModelDeviceRow: View {
    let device: DeviceSummary
    let maxSessions: Int

    var body: some View {
        VStack(spacing: 0) {
            ModelDeviceColumns {
                Text(verbatim: device.lastSeen.relativeString)
                    .font(.sansCaption)
                    .lineLimit(1)
            } sessions: {
                BarValue(text: device.sessions.compact, fraction: share, color: .surfaceTrack, barHeight: 25.5)
                    .frame(height: 18)
            } os: {
                Text(verbatim: osVersion)
                    .font(.monoCaption)
                    .foregroundStyle(Color.textMuted)
                    .lineLimit(1)
            } crashes: {
                Text(verbatim: device.crashes > 0 ? "\(device.crashes)" : "—")
                    .font(device.crashes > 0 ? .monoValueStrong : .monoValue)
                    .monospacedDigit()
                    .foregroundStyle(device.crashes > 0 ? Color.textDanger : Color.textSecondary)
            }
            .lineLimit(1)
            .frame(height: .rowRegular)

            Separator.dashed
        }
        .frame(maxWidth: .infinity)
        .contentShape(.rect)
    }

    private var osVersion: String {
        DeviceOSRange(versions: [device.osVersion]).shortLabel ?? device.osVersion
    }

    private var share: Double {
        maxSessions > 0 ? Double(device.sessions) / Double(maxSessions) : 0
    }
}
