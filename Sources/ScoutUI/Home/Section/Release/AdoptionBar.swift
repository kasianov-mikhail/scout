//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct AdoptionBar: View {
    let versions: [ReleaseAdoption.Version]
    let height: CGFloat
    let labelInset: CGFloat

    var body: some View {
        GeometryReader { proxy in
            let gaps = CGFloat(max(versions.count - 1, 0)) * 2
            let width = max(proxy.size.width - gaps, 0)

            HStack(spacing: .space2) {
                ForEach(Array(versions.enumerated()), id: \.element.id) { index, version in
                    Rectangle()
                        .fill(version.stability.level.color.opacity(index == 0 ? 1 : 0.55))
                        .frame(width: width * CGFloat(version.share))
                        .overlay(alignment: .leading) {
                            if version.showsLabel {
                                Text(verbatim: version.id)
                                    .font(.monoCaptionStrong)
                                    .foregroundStyle(index == 0 || version.stability.level == .watch ? Color.black : Color.textPrimary)
                                    .lineLimit(1)
                                    .padding(.leading, labelInset)
                            }
                        }
                }
            }
            .animation(.barResize, value: versions.map(\.share))
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: .radiusBlock))
        .accessibilityHidden(true)
    }
}

#Preview {
    AdoptionBar(
        versions: ReleaseAdoption.sample.versions,
        height: 32,
        labelInset: 6
    )
    .padding()
}
