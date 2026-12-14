//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct ResourceListView: View {
    @StateObject var provider = IncidentTilesProvider<ResourceException>()

    var body: some View {
        IncidentList(provider: provider) { _ in
            SectionGap()
                .padding(.top, .space12)

            Placeholder(
                text: "No resource exceptions",
                systemImage: "checkmark.shield",
                description: "No resource exceptions in this period"
            )
        } destination: { tally, range in
            IncidentGroupLoader(tally: tally, range: range) { occurrences in
                ResourceGroupDetailView(occurrences: occurrences)
            }
        }
    }
}

#Preview {
    NavigationStack {
        ResourceListView(provider: .init(.success(IncidentTile<ResourceException>.samples)))
    }
    .environmentObject(Tint())
}
