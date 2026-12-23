//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct HomeActivitySection: View {
    private static let zoomID = "activity"

    let users: ActiveUsers
    let activity: ActivityProvider
    let sessions: StatProvider
    let zoom: Namespace.ID

    @Binding private var path: NavigationPath

    @State private var selected = HomeActivitySelection.dau
    @Environment(\.developmentPendingDays) private var pendingDays

    init(users: ActiveUsers, activity: ActivityProvider, sessions: StatProvider, zoom: Namespace.ID, path: Binding<NavigationPath>) {
        self.users = users
        self.activity = activity
        self.sessions = sessions
        self.zoom = zoom
        self._path = path
    }

    var body: some View {
        section.navigationDestination(for: HomeActivitySelection.self) { destination in
            Group {
                switch destination {
                case .dau:
                    ActivityView(activity: activity)
                case .sessions:
                    SessionsView(sessions: sessions, activity: activity)
                case .devices:
                    DevicesView()
                }
            }
            .zoomTransition(Self.zoomID, in: zoom)
        }
    }

    private var section: some View {
        let isEmpty = users.isEmpty && !pendingDays.contains { users.start...users.end ~= $0 }

        return Group {
            if isEmpty {
                Empty(start: users.start, end: users.end) {
                    path.append(HomeActivitySelection.dau)
                }
            } else {
                content(users: users)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            path.append(isEmpty ? HomeActivitySelection.dau : selected)
        }
        .zoomSource(Self.zoomID, in: zoom)
    }

    private func content(users: ActiveUsers) -> some View {
        Section {
            Header(title: "Activity") {
                HomeSectionExpandButton {
                    path.append(selected)
                }
                .accessibilityLabel(Text(verbatim: selected.showAllLabel))
            }

            Separator()
        } content: {
            ReadoutTabStrip(
                values: users.metrics,
                isSelected: { $0.kind == selected },
                isLoading: false,
                onSelect: { selected = $0.kind },
                indicator: { metric in
                    Rectangle()
                        .fill(metric.kind.accent)
                        .frame(height: 2)
                }
            ) { metric, isActive in
                ActiveUserMetricView(metric: metric, isActive: isActive)
            }

            if let metric = users.metric(selected) {
                HomeActiveUsersChart(metric: metric, start: users.start, end: users.end)
                    .padding(.top, .space12)
            }

            footer(users: users)
                .padding(.top, .space10)
        }
    }

    private func footer(users: ActiveUsers) -> some View {
        HStack(spacing: 0) {
            switch selected {
            case .dau:
                Text(verbatim: "Stickiness ")

                Text(verbatim: users.stickinessLabel)
                    .font(.sansCaptionStrong)
                    .foregroundStyle(Color.textPrimary)

                Text(verbatim: " · \(users.sessionsPerUserLabel) sessions per user")
            case .sessions:
                if let median = users.medianSessionLabel {
                    Text(verbatim: "Median ")

                    Text(verbatim: median)
                        .font(.sansCaptionStrong)
                        .foregroundStyle(Color.textPrimary)

                    Text(verbatim: " · \(users.sessionsPerUserLabel) sessions per user")
                } else {
                    Text(verbatim: "\(users.sessionsPerUserLabel) sessions per user")
                }
            case .devices:
                if users.newDevicesToday {
                    Text(verbatim: "First seen today · ")
                }

                Text(verbatim: users.devicesThisWeekLabel)
                    .font(.sansCaptionStrong)
                    .foregroundStyle(Color.textPrimary)

                Text(verbatim: " this week")
            }
        }
        .font(.sansCaption)
        .foregroundStyle(Color.textMuted)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }
}

@available(iOS 17.0, macOS 14.0, *)
#Preview {
    @Previewable @Namespace var zoom
    @Previewable @State var path = NavigationPath()

    NavigationStack(path: $path) {
        ScrollView {
            HomeActivitySection(
                users: .sample,
                activity: ActivityProvider(.success(ActivityPoint.samples)),
                sessions: StatProvider(.success(.sample), subject: .sessions),
                zoom: zoom,
                path: $path
            )
        }
        .scrollIndicators(.hidden)
    }
}
