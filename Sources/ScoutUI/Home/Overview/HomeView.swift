//
// Copyright 2025 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import DemoConnector
import Scout
import SwiftUI

struct HomeView: View {
    @State private var backend: Backend?

    @State private var path = NavigationPath()
    @State private var pendingDays: Set<Date> = []

    @StateObject private var tint = Tint()

    init(backends: [Backend]) {
        let storage = RecordCacheStorage()
        let cache = RecordCache(storage: storage)

        let backend = backends.first(where: \.isCloudKit).map { backend in
            var backend = backend
            backend.database = CachingDatabase(
                base: backend.database,
                scope: backend.id,
                cache: cache,
                now: { Date() },
                types: [Event.recordType],
                mutableHistoryStart: DevelopmentDataFill.isEnabled ? Date().startOfDay.addingDay(-30) : nil
            )
            return backend
        }
        _backend = State(initialValue: backend ?? backends.first { isDemoDatabase($0.database) })
    }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if let backend {
                    HomeOverview(backend: backend, path: $path)
                } else {
                    ErrorView(description: "Pass a CloudKit backend to inspect Scout data.", retry: nil)
                }
            }
            .toolbarBackground(.visible, for: .navigationBar)
            .navigationTitle(en: "Home")
            .inlineNavigationTitle(divider: nil)
            .toolbar {
                if let backend, isDemoDatabase(backend.database) {
                    ToolbarItem(placement: .principal) {
                        demoTitle
                    }
                }
            }
            .dismissable()
            .id(backend?.id)
        }
        .background {
            Rectangle().fill(.background).ignoresSafeArea()
        }
        .imageScale(.medium)
        .dynamicTypeSize(.large)
        .font(.sansBody)
        .environment(\.locale, Locale(identifier: "en_US"))
        .tint(tint.value)
        .environment(\.database, backend?.database ?? DefaultDatabase())
        .environmentObject(tint)
        .modifier(DevelopmentPendingDays(days: $pendingDays))
    }

    private var demoTitle: some View {
        HStack(spacing: .space6) {
            Text(verbatim: "Home")
                .font(.headline)

            Text(verbatim: "DEMO")
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.7)
                .foregroundStyle(Color.textCaution)
                .padding(.horizontal, .space4)
                .frame(height: 16)
                .background(Color.tintCaution, in: RoundedRectangle(cornerRadius: .radiusBar))
                .overlay {
                    RoundedRectangle(cornerRadius: .radiusBar)
                        .strokeBorder(Color.lineTintCaution, lineWidth: .strokeHairline)
                }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

extension View {
    /// Presents the Scout dashboard modally over this view.
    ///
    /// The dashboard is always shown as a full-screen cover on iOS (a sheet on macOS, which has no
    /// full-screen cover presentation), never pushed onto a navigation stack, so it keeps its own
    /// navigation and environment self-contained.
    ///
    /// - Parameters:
    ///   - isPresented: A binding that controls whether the dashboard is shown.
    ///   - backends: The dashboard uses the first CloudKit backend, or the first demo backend if no CloudKit backend is provided.
    /// - Returns: A view that presents the dashboard over this view while `isPresented` is `true`.
    ///
    public func scoutHome(isPresented: Binding<Bool>, backends: [Backend]) -> some View {
        #if os(iOS)
            fullScreenCover(isPresented: isPresented) {
                HomeView(backends: backends)
            }
        #else
            sheet(isPresented: isPresented) {
                HomeView(backends: backends)
            }
        #endif
    }
}

#Preview("No CloudKit Backend") {
    HomeView(backends: [])
}
