//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

private let nameWidths: [CGFloat] = [106, 77, 134, 58]

extension EventList {
    struct Placeholder: View {
        var showsSlowNotice = false

        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var dimmed = false

        var body: some View {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(0..<(showsSlowNotice ? 18 : 16), id: \.self) { index in
                    EventLoadingRow(index: index, showsSlowNotice: showsSlowNotice)
                }
            }
            .padding(.horizontal, .spaceGutter)
            .opacity(dimmed ? 0.6 : 1)
            .animation(pulse, value: dimmed)
            .task(id: showsSlowNotice && !reduceMotion) {
                dimmed = showsSlowNotice && !reduceMotion
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "Loading"))
        }

        private var pulse: Animation? {
            guard showsSlowNotice, !reduceMotion else {
                return nil
            }

            return .easeInOut(duration: 1.2).repeatForever(autoreverses: true)
        }
    }
}

struct EventPagePlaceholder: View {
    private let opacities = [1.0, 0.6, 0.3]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(opacities.indices, id: \.self) { index in
                EventLoadingRow(index: index, isPage: true)
                    .opacity(opacities[index])
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Loading more events"))
    }
}

private struct EventLoadingRow: View {
    let index: Int
    var showsSlowNotice = false
    var isPage = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var delay: Double {
        Double(index) * 0.08
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: .space10) {
                bar(width: 13, height: 13, cornerRadius: showsSlowNotice || isPage ? .radiusRound : .radiusBadge)
                    .frame(width: 16, height: 16)

                bar(width: nameWidths[index % nameWidths.count], height: 10)
                    .frame(maxWidth: .infinity, alignment: .leading)

                bar(width: 46, height: 8)
                    .frame(width: 68, alignment: .trailing)
            }
            .padding(.horizontal, .spaceGutter)
            .frame(height: .rowRegular)

            if !isPage || index < 2 {
                Separator()
                    .padding(.leading, 42)
            }
        }
        .padding(.horizontal, -.spaceGutter)
    }

    @ViewBuilder
    private func bar(width: CGFloat, height: CGFloat, cornerRadius: CGFloat = .radiusBlock) -> some View {
        if showsSlowNotice || isPage || reduceMotion {
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(Color.surfaceSkeleton)
                .frame(width: width, height: height)
        } else {
            SkeletonBar(width: width, height: height, delay: delay, cornerRadius: cornerRadius)
        }
    }
}

#Preview {
    NavigationStack {
        ScrollView {
            EventList<EmptyView>.Placeholder()
        }
        .scrollIndicators(.hidden)
        .navigationTitle(en: "Events")
    }
}
