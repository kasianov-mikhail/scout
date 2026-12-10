//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct AlertListView: View {
    @ObservedObject var provider: AlertProvider

    @Environment(\.database) private var database
    @State private var creation: Creation?

    private enum Creation: String, Identifiable {
        case composer
        case templates

        var id: String { rawValue }
    }

    init(provider: AlertProvider, startsCreating: Bool = false) {
        self.provider = provider
        self._creation = State(initialValue: startsCreating ? .composer : nil)
    }

    var body: some View {
        Rules(provider: provider, onShowTemplates: { creation = .templates })
            .animation(.easeOut(duration: 0.2), value: provider.isLoading)
            .loadingInk(isLoading: provider.isLoading)
            .navigationTitle(en: "Alerts")
            .inlineNavigationTitle(divider: nil)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button {
                            creation = .composer
                        } label: {
                            Text(verbatim: "New Alert")
                        }

                        Button {
                            creation = .templates
                        } label: {
                            Text(verbatim: "From Template")
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(item: $creation) {
                Task { await provider.fetchLatest(in: database) }
            } content: { creation in
                switch creation {
                case .composer:
                    NavigationStack {
                        AlertComposerView(provider: provider)
                    }
                    .opaquePresentation()
                case .templates:
                    AlertTemplateListView(provider: provider)
                        .opaquePresentation()
                }
            }
            .task {
                await provider.fetchIfNeeded(in: database)
            }
            .notificationStatus(of: provider)
    }
}

#Preview("Alerts") {
    NavigationStack {
        AlertListView(provider: .init(.success(AlertStatus.samples)))
    }
}

#Preview("Empty") {
    NavigationStack {
        AlertListView(provider: .init(.success([])))
    }
}

#Preview("Loading") {
    NavigationStack {
        AlertListView(provider: .init())
    }
}
