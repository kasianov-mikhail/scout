//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct FilterLevelsView: View {
    @ObservedObject var draft: FilterDraft

    private static let rows: [[EventLevel]] = [
        [.trace, .debug, .info, .notice],
        [.warning, .error, .critical],
    ]

    var body: some View {
        FilterSection(title: "Levels") {
            VStack(alignment: .leading, spacing: .space6) {
                FilterBox {
                    VStack(spacing: 0) {
                        ForEach(Self.rows.indices, id: \.self) { index in
                            let levels = Self.rows[index]

                            HStack(spacing: 0) {
                                ForEach(levels.indices, id: \.self) { levelIndex in
                                    FilterSegment(
                                        title: levels[levelIndex].description,
                                        isSelected: draft.isSelected(levels[levelIndex]),
                                        ink: levels[levelIndex].filterInk,
                                        fill: levels[levelIndex].filterTint,
                                        showsDivider: levelIndex < levels.count - 1,
                                        alignment: .center
                                    ) {
                                        draft.toggle(levels[levelIndex])
                                    }
                                }
                            }
                            .overlay(alignment: .bottom) {
                                if index < Self.rows.count - 1 {
                                    Separator()
                                }
                            }
                        }
                    }
                }

                Text(verbatim: "Pick none to see every level.")
                    .font(.scoutCaption)
                    .frame(height: 17)
                    .foregroundStyle(Color.textMuted)
            }
        }
    }
}

extension EventLevel {
    fileprivate var filterInk: Color {
        switch self {
        case .warning:
            .textCaution
        case .error:
            .textWarning
        case .critical:
            .textDanger
        default:
            .textPrimary
        }
    }

    fileprivate var filterTint: Color {
        switch self {
        case .warning:
            .tintCaution
        case .error:
            Color.fillWarning.opacity(0.14)
        case .critical:
            .tintDanger
        default:
            .surfaceGrey
        }
    }
}

#Preview {
    FilterLevelsView(draft: FilterDraft(query: .constant(EventQuery(levels: [.error]))))
        .padding(.space16)
}
