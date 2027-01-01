//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import DemoConnector
import Scout
import SwiftUI

/// A standalone launcher for exploring Scout with local sample data.
public struct DemoStartView: View {
    @State private var selection = 0

    @State private var pendingDay: Int?
    @State private var backend: Backend?
    @State private var showsScout = false

    public init() {}

    private let guide = URL(string: "https://github.com/kasianov-mikhail/scout/blob/main/docs/USAGE.md")!

    private let days = [
        DemoDay(story: .calmDay, title: "A calm day", detail: "No crashes in the past week", bars: [6, 7, 6, 8, 7, 6, 7, 8, 6, 7, 6, 7], highlight: nil),
        DemoDay(story: .badRelease, title: "A bad release", detail: "A crash on checkout", bars: [6, 7, 6, 7, 8, 18, 24, 28, 22, 16, 10, 8], highlight: .init(range: 5...9, tone: .danger)),
        DemoDay(story: .outage, title: "An outage", detail: "The API is down for 40 minutes", bars: [7, 8, 7, 6, 28, 28, 28, 28, 7, 8, 7, 6], highlight: .init(range: 4...7, tone: .outage)),
    ]

    public var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                scenarioPicker
                    .padding(.top, 98)
                    .padding(.horizontal, .spaceGutter)
            }
            .scrollIndicators(.hidden)

            actions
                .padding(.horizontal, .spaceGutter)
                .padding(.bottom, 30)
        }
        .background(Color.surface)
        .dynamicTypeSize(.large)
        .ignoresSafeArea()
        .scoutHome(isPresented: $showsScout, backends: backend.map { [$0] } ?? [])
        .task(id: pendingDay) {
            await openSelectedDay()
        }
        .onChange(of: showsScout) { isPresented in
            if !isPresented {
                backend = nil
            }
        }
    }

    private var scenarioPicker: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: "DEMO")
                .font(.sansLabelCaps)
                .tracking(0.72)
                .foregroundStyle(Color.textCaution)
                .frame(height: 16)
                .badgeStyle(fill: Color.tintCaution)
                .overlay {
                    RoundedRectangle(cornerRadius: .radiusBadge)
                        .strokeBorder(Color.lineTintCaution, lineWidth: .strokeHairline)
                }

            Text(verbatim: "Pick a day to explore")
                .font(.sansHeadline)
                .frame(height: 34, alignment: .leading)
                .padding(.top, .space12)

            (Text(verbatim: "Each one is sample data from ")
                + Text(verbatim: "northwind-shop").foregroundColor(Color.textPrimary)
                + Text(verbatim: ", a made-up store. Same app, different trouble."))
                .font(.sansBody)
                .lineSpacing(4)
                .foregroundStyle(Color.textSecondary)
                .frame(minHeight: 46, alignment: .top)
                .padding(.top, .space8)

            VStack(spacing: .space10) {
                ForEach(days.indices, id: \.self) { index in
                    Button {
                        selection = index
                    } label: {
                        DemoDayCard(day: days[index], isSelected: selection == index)
                    }
                    .buttonStyle(.solid)
                    .accessibilityAddTraits(selection == index ? [.isSelected] : [])
                }
            }
            .padding(.top, 14)
            .hapticFeedback(.selection, trigger: selection)
            .disabled(pendingDay != nil)

            Text(verbatim: "Close Scout to explore a different day.")
                .font(.sansCaption)
                .foregroundStyle(Color.textMuted)
                .padding(.top, 14)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var actions: some View {
        VStack(spacing: .space6) {
            Button {
                pendingDay = selection
            } label: {
                Text(verbatim: pendingDay == nil ? "Open Scout" : "Opening Scout…")
            }
            .buttonStyle(.prominent)
            .disabled(pendingDay != nil)

            Link(destination: guide) {
                Text(verbatim: "Add Scout to your app")
                    .font(.sansBody)
                    .foregroundStyle(Color.textLink)
                    .frame(maxWidth: .infinity)
                    .frame(height: .sizeTouchTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.solid)
        }
    }

    private func openSelectedDay() async {
        guard let pendingDay else {
            return
        }

        let story = days[pendingDay].story
        let prepared = await Task.detached(priority: .userInitiated) {
            Backend.demo(story: story)
        }.value

        guard !Task.isCancelled else {
            return
        }

        backend = prepared
        showsScout = true
        self.pendingDay = nil
    }
}

struct DemoDay {
    enum Tone {
        case danger
        case outage
    }

    struct Highlight {
        let range: ClosedRange<Int>
        let tone: Tone
    }

    let story: DemoStory
    let title: String
    let detail: String
    let bars: [CGFloat]
    let highlight: Highlight?
}

#Preview("Demo Start") {
    DemoStartView()
}
