//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct SessionTimelineRowView: View {
    let row: SessionTimelineRow
    let eventCount: Int?

    var body: some View {
        Group {
            if isNavigable {
                NavigationLink {
                    destination
                } label: {
                    content
                }
                .buttonStyle(.solid)
            } else {
                content
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var content: some View {
        ZStack(alignment: .topLeading) {
            Canvas { context, size in
                var path = Path()
                path.move(to: CGPoint(x: 24, y: railTop))
                path.addLine(to: CGPoint(x: 24, y: min(railBottom, size.height)))

                context.stroke(
                    path,
                    with: .color(railColor),
                    style: StrokeStyle(lineWidth: 2, dash: railDashed ? [4, 4] : [])
                )
            }

            marker

            HStack(spacing: .space8) {
                Text(verbatim: row.title)
                    .font(titleFont)
                    .italic(isGap)
                    .foregroundStyle(titleColor)
                    .fadingLine()

                if let subtitle = row.subtitle {
                    Text(verbatim: subtitle)
                        .font(subtitleFont)
                        .foregroundStyle(Color.textSecondary)
                        .fadingLine()
                        .layoutPriority(-1)
                }

                if let level = row.level {
                    chip(level.sessionLabel, level: level)
                }

                Spacer(minLength: 8)

                if let time = row.time {
                    Text(verbatim: time)
                        .font(.monoValue)
                        .foregroundStyle(Color.textSecondary)
                        .fixedSize()
                }
            }
            .padding(.leading, 56)
            .padding(.trailing, .spaceGutter)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: row.height)
        .padding(.top, row.kind == .start ? .space8 : 0)
        .background(tint ?? Color.clear)
    }

    private var isNavigable: Bool {
        switch row.kind {
        case .event, .crash, .hang, .resource:
            true
        default:
            false
        }
    }

    @ViewBuilder
    private var destination: some View {
        switch row.kind {
        case .event(let event):
            let context = event.sessionID.map { EventContextProvider(sessionID: $0, deviceID: event.deviceID, eventCount: eventCount) }
            EventView(event: event, context: context)
        case .crash(let crash):
            CrashDetailView(crash: crash, context: IncidentContextProvider(crash, eventCount: eventCount))
        case .hang(let hang):
            HangDetailView(hang: hang, context: IncidentContextProvider(hang, eventCount: eventCount))
        case .resource(let resource):
            ResourceDetailView(resource: resource, context: IncidentContextProvider(resource, eventCount: eventCount))
        default:
            EmptyView()
        }
    }
}
