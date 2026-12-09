//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

extension RetentionView {
    struct Empty: View {
        var body: some View {
            VStack(spacing: 0) {
                preview
                    .padding(.horizontal, .gutter)

                Message()
                    .padding(.top, .space24)
                    .padding(.horizontal, .space24)
            }
        }

        private var preview: some View {
            VStack(alignment: .leading, spacing: 0) {
                EmptyBar(width: 170, height: 26, cornerRadius: .radiusBadge)
                    .padding(.top, .space20)
                    .padding(.bottom, .space16)

                Separator.dashed

                HStack(spacing: 0) {
                    ForEach(0..<3) { index in
                        VStack(alignment: .leading, spacing: .space6) {
                            EmptyBar(width: 44, height: 9)
                            EmptyBar(width: 70, height: 20, cornerRadius: .radiusBadge)
                        }
                        .padding(.leading, index == 0 ? 0 : .space12)
                        .padding(.top, .space16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .frame(height: 90, alignment: .top)
                        .overlay(alignment: .trailing) {
                            if index < 2 {
                                Separator(axis: .vertical, color: .lineSubtle)
                            }
                        }
                    }
                }
                Separator.dashed

                VStack(spacing: 0) {
                    ForEach([226.0, 184, 176, 152], id: \.self) { width in
                        HStack(spacing: .space8) {
                            EmptyBar(width: 39, height: 8)
                                .frame(width: 52, alignment: .leading)
                            EmptyBar(height: 18)
                                .frame(maxWidth: width)
                            Spacer(minLength: 0)
                            EmptyBar(width: 47, height: 8)
                        }
                        .frame(height: .rowTable)
                    }
                }
                .padding(.top, 68)
            }
            .mask {
                LinearGradient(
                    stops: [.init(color: .black, location: 0.06), .init(color: .clear, location: 1)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .accessibilityHidden(true)
        }

        struct Message: View {
            var day: RetentionDay?
            var availableDate: Date?

            var body: some View {
                VStack(spacing: .space4) {
                    Text(verbatim: "Not enough data yet")
                        .font(.scoutTitle)

                    Text(verbatim: explanation)
                        .font(.scoutRow)
                        .foregroundStyle(Color.textMuted)
                        .multilineTextAlignment(.center)

                    if let availableDate {
                        let format = Date.FormatStyle(locale: Locale(identifier: "en_US"), timeZone: .gmt)
                            .month(.abbreviated)
                            .day()

                        Text(verbatim: "First results expected \(availableDate.formatted(format)).")
                            .font(.scoutCaptionStrong)
                            .foregroundStyle(Color.textMuted)
                            .padding(.top, .space4)
                    }
                }
                .frame(maxWidth: .infinity)
            }

            private var explanation: String {
                guard let day else {
                    return "Retention appears after your app records installs and has time to measure return visits."
                }
                return "Day \(day.rawValue) retention needs a complete week of installs and \(day.rawValue) more \(day.rawValue == 1 ? "day" : "days")."
            }
        }
    }
}

#Preview("Retention empty") {
    NavigationStack {
        RetentionView(provider: .init(.success([])))
    }
}
