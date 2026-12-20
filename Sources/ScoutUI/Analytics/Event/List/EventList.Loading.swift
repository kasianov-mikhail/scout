//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

extension EventList {
    struct Loading: View {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Binding var showsSlowNotice: Bool

        var body: some View {
            ScrollView {
                Placeholder(showsSlowNotice: showsSlowNotice)
                    .accessibilityHidden(showsSlowNotice)
            }
            .scrollIndicators(.hidden)
            .scrollDisabled(showsSlowNotice)
            .task {
                showsSlowNotice = false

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
                FeedbackMessage(
                    systemImage: "clock",
                    title: "Taking longer than usual",
                    description: "Scout is still loading events. You can wait or come back later.",
                    descriptionWidth: 342,
                    titleIsHeader: true
                )

                Button(action: cancel) {
                    Text(verbatim: "Cancel")
                        .font(.sansBody)
                        .foregroundStyle(Color.textLink)
                        .frame(height: .sizeTouchTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, .spaceGutter)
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
