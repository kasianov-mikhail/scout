//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

extension EventList {
    struct Loading: View {
        @Environment(\.dismiss) private var dismiss
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var showsSlowNotice = false

        var body: some View {
            ScrollView {
                Placeholder(showsSlowNotice: showsSlowNotice)
                    .accessibilityHidden(showsSlowNotice)
            }
            .scrollIndicators(.hidden)
            .scrollDisabled(showsSlowNotice)
            .overlay {
                if showsSlowNotice {
                    SlowNotice(cancel: dismiss.callAsFunction)
                        .padding(.bottom, 60)
                        .transition(.opacity)
                }
            }
            .task {
                guard (try? await Task.sleep(for: .seconds(3))) != nil, !Task.isCancelled else {
                    return
                }

                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                    showsSlowNotice = true
                }
            }
        }
    }

    struct SlowNotice: View {
        let cancel: () -> Void

        var body: some View {
            VStack(spacing: 0) {
                Image(systemName: "clock")
                    .font(.book(size: 24))
                    .foregroundStyle(Color.textMuted)
                    .frame(width: 64, height: 64)
                    .background(Color.surfaceGrey, in: Circle())
                    .accessibilityHidden(true)

                Text(verbatim: "Taking longer than usual")
                    .font(.scoutTitle)
                    .padding(.top, .space12)
                    .accessibilityAddTraits(.isHeader)

                Text(verbatim: "Scout is still loading events. You can wait or come back later.")
                    .font(.scoutRow)
                    .foregroundStyle(Color.textMuted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 342)
                    .padding(.top, .space4)

                Button(action: cancel) {
                    Text(verbatim: "Cancel")
                        .font(.scoutBody)
                        .foregroundStyle(Color.textLink)
                        .frame(height: .touchTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, .gutter)
            .frame(maxWidth: .infinity)
            .background {
                LinearGradient(
                    stops: [
                        .init(color: .surface.opacity(0), location: 0),
                        .init(color: .surface, location: 0.25),
                        .init(color: .surface, location: 0.75),
                        .init(color: .surface.opacity(0), location: 1),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .padding(.vertical, -72)
                .allowsHitTesting(false)
            }
        }
    }
}

#Preview("Events — slow loading") {
    NavigationStack {
        EventList(provider: .init())
            .navigationTitle(en: "Events")
    }
}
