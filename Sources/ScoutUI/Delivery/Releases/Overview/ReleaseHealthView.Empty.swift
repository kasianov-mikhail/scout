//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

extension ReleaseHealthView {
    struct Empty: View {
        var body: some View {
            VStack(spacing: 0) {
                preview
                    .padding(.horizontal, .gutter)

                message
                    .padding(.top, .space18)
                    .padding(.horizontal, .space24)
            }
        }

        private var preview: some View {
            VStack(alignment: .leading, spacing: 0) {
                EmptyBar(width: 171, height: 26, cornerRadius: .radiusBadge)
                    .padding(.top, .space16)

                EmptyBar(height: 32)
                    .padding(.top, 15)
                    .padding(.bottom, 35)

                Separator.dashed

                ForEach(0..<3) { _ in
                    EmptyRow()
                }
            }
            .mask {
                LinearGradient(
                    stops: [.init(color: .black, location: 0.11), .init(color: .clear, location: 1)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .accessibilityHidden(true)
        }

        private var message: some View {
            VStack(spacing: 0) {
                Image(systemName: "tag")
                    .font(.book(size: 24))
                    .foregroundStyle(Color.textMuted)
                    .frame(width: 64, height: 64)
                    .background(Color.surfaceGrey, in: Circle())
                    .accessibilityHidden(true)

                Text(verbatim: "No releases yet")
                    .font(.scoutTitle)
                    .padding(.top, .space12)

                Text(verbatim: "A release appears when your app reports data for that version.")
                    .font(.scoutRow)
                    .foregroundStyle(Color.textMuted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 338)
                    .padding(.top, .space4)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private struct EmptyRow: View {
        var body: some View {
            HStack(spacing: .space12) {
                Circle()
                    .strokeBorder(Color.lineSubtle, style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
                    .frame(width: 30, height: 30)

                VStack(alignment: .leading, spacing: .space8) {
                    EmptyBar(width: 47, height: 12)
                    EmptyBar(height: 8)
                        .frame(maxWidth: 154)
                }

                Spacer(minLength: 0)

                VStack(alignment: .trailing, spacing: .space8) {
                    EmptyBar(width: 56, height: 12)
                    EmptyBar(width: 46, height: 8)
                }
            }
            .frame(height: .rowChart)
            .overlay(alignment: .bottom) {
                Separator.dashed
            }
        }
    }
}

#Preview("Releases empty") {
    NavigationStack {
        ReleaseHealthView(provider: .init(.success([])))
    }
}
