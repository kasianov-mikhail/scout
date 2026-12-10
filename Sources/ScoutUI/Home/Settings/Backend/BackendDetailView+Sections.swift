//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import Scout
import SwiftUI

extension BackendDetailView {
    @ViewBuilder
    func addressColumns(for backend: BackendHealth) -> some View {
        SettingsColumnRow {
            switch backend.engine {
            case .cloudKit:
                SettingsColumn(title: "Database", value: report.database ?? "Public")
                SettingsColumn(title: "Schema", value: report.schema, skeletonWidth: 77)
                SettingsColumn(title: report.symbolsTitle, value: report.symbolsState, skeletonWidth: 70, isLast: true)
            case let .server(info):
                SettingsColumn(title: "Transport", value: info.isSecure ? "HTTPS" : "HTTP")
                SettingsColumn(title: "API key", value: info.hasAPIKey ? "Set" : "Not set")
                SettingsColumn(title: report.symbolsTitle, value: report.symbolsState, skeletonWidth: 70, isLast: true)
            case .local:
                SettingsColumn(title: "Transport", value: "On Device")
                SettingsColumn(title: "API key", value: "Not set")
                SettingsColumn(title: report.symbolsTitle, value: report.symbolsState, skeletonWidth: 70, isLast: true)
            }
        }
    }

    @ViewBuilder
    func storageCard(for backend: BackendHealth) -> some View {
        SettingsCard {
            if backend.isCloud {
                HStack(spacing: 0) {
                    SettingsReadoutRow(
                        value: report.storage,
                        caption: report.storageCaption ?? "counted by Scout as it writes",
                        skeletonWidth: 68
                    )

                    SettingsCardAction(title: "Console") {
                        openConsole()
                    }
                }
            } else {
                SettingsReadoutRow(
                    value: report.storage,
                    caption: report.storageCaption,
                    captionSkeletonWidth: report.storage == nil ? 92 : nil,
                    skeletonWidth: 62
                )

                SettingsColumnRow {
                    SettingsColumn(title: "Events", value: report.eventCount)
                    SettingsColumn(title: "Sessions", value: report.sessionCount)
                    SettingsColumn(title: "Metrics", value: report.metricCount, isLast: true)
                }
            }
        }
    }

    @ViewBuilder
    func errorsSection(for backend: BackendHealth) -> some View {
        if backend.isCloud {
            SettingsLabel(title: "SEND ERRORS · 24 H")

            SettingsCard {
                SettingsReadoutRow(
                    value: report.sendErrors,
                    caption: "devices could not send",
                    skeletonWidth: 13
                )
            }

            SettingsNote(text: "Reported by devices once they reach iCloud again. CloudKit itself does not share its error rate.")
        } else {
            SettingsLabel(title: "INTAKE ERRORS · 24 H")

            SettingsCard {
                SettingsReadoutRow(
                    value: report.errorRate,
                    caption: report.errorRate == nil ? nil : report.requestCount,
                    captionSkeletonWidth: report.requestCount == nil ? 160 : nil,
                    skeletonWidth: 50
                )

                SettingsColumnRow {
                    SettingsColumn(title: "Server 5xx", value: report.serverErrors, skeletonWidth: 40)
                    SettingsColumn(title: "Too large", value: report.tooLarge, skeletonWidth: 10)
                    SettingsColumn(title: "Bad key", value: report.badKey, skeletonWidth: 10, isLast: true)
                }
            }
        }
    }
}
