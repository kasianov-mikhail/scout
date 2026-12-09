//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

extension HangListView {
    struct Empty: View {
        @Binding var range: IncidentRange

        var body: some View {
            VStack(spacing: 0) {
                SectionGap()
                    .padding(.top, 35)

                IncidentGrid(count: 2) { index in
                    EmptyTile(isLeading: index == 0)
                }
                .padding(.horizontal, .gutter)
                .mask {
                    LinearGradient(
                        stops: [.init(color: .black, location: 0.15), .init(color: .clear, location: 1)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
                .accessibilityHidden(true)

                message
                    .padding(.top, 32)
                    .padding(.horizontal, .gutter)
            }
        }

        private var title: String {
            range == .year ? "No hangs in the past year" : "No hangs in \(range.title)"
        }

        private var message: some View {
            VStack(spacing: 0) {
                Image(systemName: "hourglass")
                    .font(.book(size: 24))
                    .foregroundStyle(Color.textMuted)
                    .frame(width: 64, height: 64)
                    .background(Color.surfaceGrey, in: Circle())
                    .accessibilityHidden(true)

                Text(verbatim: title)
                    .font(.scoutTitle)
                    .padding(.top, .space12)

                Text(verbatim: "No unresponsive main threads in this period.")
                    .font(.scoutRow)
                    .foregroundStyle(Color.textMuted)
                    .multilineTextAlignment(.center)
                    .padding(.top, .space4)

                if let widerRange = range.wider {
                    Button {
                        range = widerRange
                    } label: {
                        Text(verbatim: widerRange == .year ? "Show past year" : "Show \(widerRange.title)")
                            .font(.scoutBody)
                            .foregroundStyle(Color.textLink)
                            .frame(height: .touchTarget)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private struct EmptyTile: View {
        let isLeading: Bool

        var body: some View {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: .space8) {
                    RoundedRectangle(cornerRadius: .radiusBlock)
                        .frame(width: 22, height: 24)
                    RoundedRectangle(cornerRadius: .radiusBlock)
                        .frame(width: 17, height: 10)
                        .padding(.top, .space18)
                }

                RoundedRectangle(cornerRadius: .radiusBlock)
                    .frame(height: 9)
                    .padding(.top, 13)

                RoundedRectangle(cornerRadius: .radiusBlock)
                    .frame(width: 120, height: 8)
                    .padding(.top, 11)

                RoundedRectangle(cornerRadius: .radiusBar)
                    .frame(height: 28)
                    .padding(.top, 13)
            }
            .foregroundStyle(Color.surfaceSkeleton)
            .padding(.top, .space18)
            .padding(.bottom, .space12)
            .padding(.leading, isLeading ? 0 : .space12)
            .padding(.trailing, isLeading ? .space12 : 0)
        }
    }
}
