//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct EventView: View {
    let event: Event

    @StateObject var param: ParamProvider
    @StateObject var stat: StatProvider
    @StateObject var context: EventContextProvider

    init(event: Event, param: ParamProvider? = nil, stat: StatProvider? = nil, context: EventContextProvider? = nil) {
        self.event = event
        self._param = StateObject(wrappedValue: param ?? ParamProvider(recordID: event.id))
        self._stat = StateObject(wrappedValue: stat ?? StatProvider(subject: .event(event.name)))
        self._context = StateObject(
            wrappedValue: context ?? EventContextProvider(sessionID: event.sessionID ?? UUID(), deviceID: event.deviceID)
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                EventHeader(event: event, showsSeparator: event.sessionID != nil)
                    .padding(.horizontal, .spaceGutter)

                if let sessionID = event.sessionID {
                    ContextSection(sessionID: sessionID, deviceID: event.deviceID, context: context)
                        .padding(.horizontal, .spaceGutter)
                        .loadingInk(isLoading: context.isLoading, delay: 0.05)
                }

                StatSection(stat: stat)
                    .loadingInk(isLoading: stat.isLoading, delay: 0.15)

                if let paramCount = visibleParamCount {
                    ParamSection(count: paramCount, event: event, param: param)
                } else if let deviceID = event.deviceID {
                    Section(rowEdges: .vertical) {
                        Separator()
                        TimelineRow(event: event, deviceID: deviceID)
                    }
                }
            }
        }
        .scrollIndicators(.hidden)
        .animation(.easeOut(duration: 0.2), value: [param.isLoading, stat.isLoading, context.isLoading])
        .navigationTint(event.level?.color)
        .monospacedNavigationTitle(en: event.name, divider: event.level?.divider ?? .lineSubtle)
        .fetchTask(providers(stat: stat, param: param, context: context))
    }

    private var visibleParamCount: Int? {
        guard let count = event.paramCount, count > 0 else {
            return nil
        }
        return count
    }

    func providers(stat: StatProvider, param: ParamProvider, context: EventContextProvider) -> [any Refreshable] {
        var providers: [any Refreshable] = [stat]
        if visibleParamCount != nil {
            providers.append(param)
        }
        if event.sessionID != nil {
            providers.append(context)
        }

        return providers
    }
}

extension EventView {
    struct EventHeader: View {
        let event: Event
        let showsSeparator: Bool

        var body: some View {
            HStack(spacing: .space10) {
                if let level = event.level {
                    Text(verbatim: level.description.uppercased())
                        .font(.sansBadge)
                        .tracking(0.3)
                        .foregroundStyle(level.badgeInk)
                        .badgeStyle(fill: level.badgeFill)
                }

                if let date = event.date {
                    Text(verbatim: eventDateFormatter.string(from: date) + " UTC")
                        .font(.sansRow)
                        .monospacedDigit()
                        .foregroundStyle(Color.textSecondary)
                }
            }
            .padding(.top, .space12)
            .bottomSpacing(.space12, separator: showsSeparator ? Separator() : nil)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private let eventDateFormatter = DateFormatter(format: "d MMM y, HH:mm")
