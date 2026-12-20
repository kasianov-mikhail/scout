//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct ConnectionRow: View {
    let connection: Connection
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: .space8) {
                Image(systemName: "circle.fill")
                    .imageScale(.medium)
                    .frame(width: .space16)
                    .foregroundStyle(connection.status.healthColor)
                    .accessibilityLabel(Text(verbatim: connection.status.healthLabel))

                Text(verbatim: connection.name)
                    .font(.sansRow)
                    .lineLimit(1)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, .spaceGutter)
            .frame(height: .rowRegular)

            .background {
                if isActive {
                    Rectangle().fill(.tint.opacity(0.12))
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.solid)
        .accessibilityAddTraits(isActive ? [.isSelected] : [])
    }
}

#Preview {
    VStack(spacing: 0) {
        ConnectionRow(connection: [Connection].samples[0], isActive: true, action: {})

        Separator()
            .padding(.leading, .spaceGutter + .space16 + .space8)
            .padding(.trailing, .spaceGutter)

        ConnectionRow(connection: [Connection].samples[1], isActive: false, action: {})
    }
    .frame(minWidth: 240)
}
