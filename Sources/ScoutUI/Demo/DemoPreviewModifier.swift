//
// Copyright 2025 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

#if DEBUG
    import DemoConnector
    import Foundation
    import Scout
    import SwiftUI

    @available(iOS 18.0, macOS 15.0, *)
    struct DemoPreviewModifier: PreviewModifier {
        static func makeSharedContext() async -> Backend {
            let now = Date()
            return await Task.detached {
                Backend.demo(now: now, startingAt: now.addingWeek(-8))
            }
            .value
        }

        func body(content: Content, context: Backend) -> some View {
            content
                .imageScale(.medium)
                .dynamicTypeSize(.large)
                .preferredColorScheme(.light)
                .font(.scoutBody)
                .environment(\.locale, Locale(identifier: "en_US"))
                .environment(\.database, context.database)
        }
    }
#endif
