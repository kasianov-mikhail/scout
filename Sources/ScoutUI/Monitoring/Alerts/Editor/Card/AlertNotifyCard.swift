//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct AlertNotifyCard: View {
    @Binding var notifies: Bool

    var body: some View {
        AlertCard {
            Button {
                notifies.toggle()
            } label: {
                HStack(spacing: .space8) {
                    VStack(alignment: .leading, spacing: .space2) {
                        Text(verbatim: "This iPhone")
                            .font(.sansRowStrong)
                            .foregroundStyle(notifies ? Color.textLink : Color.textPrimary)

                        Text(verbatim: notifies ? "Push notification" : "Off")
                            .font(.sansMicro)
                            .foregroundStyle(notifies ? Color.textLink : Color.textMuted)
                    }

                    Spacer(minLength: 0)

                    if notifies {
                        Image(systemName: "checkmark")
                            .font(.sansLabelCaps)
                            .foregroundStyle(Color.fillAccent)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: .rowSubtitle)
                .padding(.horizontal, .space8)
                .background(notifies ? Color.surfaceSelected : Color.clear)
                .contentShape(Rectangle())
            }
            .buttonStyle(.solid)
        }
    }
}
