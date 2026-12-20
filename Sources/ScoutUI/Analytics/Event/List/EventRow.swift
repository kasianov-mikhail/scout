//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct EventRow: View {
    let event: Event

    var body: some View {
        let tint = event.level?.color

        VStack(spacing: 0) {
            NavigationLink {
                EventView(event: event)
            } label: {
                HStack(spacing: .space10) {
                    EventLevelGlyph(level: event.level)
                        .frame(width: 16, height: 16)

                    Text(verbatim: event.name)
                        .font(.monoEventName)
                        .foregroundStyle(event.level == .critical ? Color.textDanger : Color.textPrimary)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fadingEdge(width: 28)

                    if let date = event.date {
                        Text(verbatim: eventTimeFormatter.string(from: date))
                            .font(.monoValue)
                            .foregroundStyle(tint == nil ? Color.textMuted : Color.textSecondary)
                            .lineLimit(1)
                            .frame(width: 68, alignment: .trailing)
                    }
                }
                .padding(.horizontal, .spaceGutter)
                .frame(height: .rowRegular)
                .contentShape(.rect)
            }
            .buttonStyle(.solid)

            Separator()
                .padding(.leading, 42)
        }
        .background(tint?.opacity(0.12) ?? Color.clear)
        .padding(.horizontal, -16)
    }
}

private let eventTimeFormatter = DateFormatter(format: "HH:mm:ss")

#Preview {
    NavigationStack {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(Event.samples.prefix(7)) { event in
                    EventRow(event: event)
                }
            }
            .padding(.horizontal, .spaceGutter)
        }
        .scrollIndicators(.hidden)
        .navigationTitle(en: "Events")
    }
    .environmentObject(Tint())
}
