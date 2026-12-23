//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

enum DevelopmentDataFill {
    static let homeLoaded = Notification.Name("ScoutDevelopmentHomeLoaded")
    static let pendingDaysChanged = Notification.Name("ScoutDevelopmentPendingDaysChanged")

    static let isEnabled: Bool = {
        #if targetEnvironment(simulator)
            ProcessInfo.processInfo.arguments.contains("--fill-missing")
        #else
            false
        #endif
    }()

    static func positions(days: [Date], values: [Int], pending: Set<Date>, includesPartialValues: Bool = false) -> [Int: Int] {
        guard !pending.isEmpty else {
            return [:]
        }

        let indices = zip(days, values).enumerated().compactMap { index, sample in
            pending.contains(sample.0) && (sample.1 == 0 || includesPartialValues) ? index : nil
        }

        return Dictionary(uniqueKeysWithValues: indices.enumerated().map { ($1, $0) })
    }
}

extension EnvironmentValues {
    @Entry var developmentPendingDays: Set<Date> = []
}

struct DevelopmentPendingDays: ViewModifier {
    @Binding var days: Set<Date>

    func body(content: Content) -> some View {
        if DevelopmentDataFill.isEnabled {
            content
                .environment(\.developmentPendingDays, days)
                .onReceive(NotificationCenter.default.publisher(for: DevelopmentDataFill.pendingDaysChanged)) { notification in
                    days = notification.object as? Set<Date> ?? []
                }
        } else {
            content
        }
    }
}
