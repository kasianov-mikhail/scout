//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

extension SessionTimelineRowView {
    var isGap: Bool {
        switch row.kind {
        case .gap:
            true
        default:
            false
        }
    }

    var titleFont: Font {
        switch row.kind {
        case .event:
            .monoEventName
        case .screen, .crash, .hang, .resource:
            .sansSubheadline
        case .start, .end:
            .sansCaptionStrong
        case .gap:
            .sansCaption
        }
    }

    var titleColor: Color {
        switch row.kind {
        case .start, .end(.background):
            .textSession
        case .end(.crash):
            .textDanger
        case .end(.live):
            .textSuccess
        case .end(.unknown), .gap:
            .textSecondary
        case .crash, .hang, .resource:
            row.incident?.textColor ?? .primary
        case .event, .screen:
            .primary
        }
    }

    var subtitleFont: Font {
        switch row.kind {
        case .crash, .hang, .resource:
            .monoValue
        default:
            .sansCaption
        }
    }

    var tint: Color? {
        switch row.kind {
        case .event:
            switch row.level {
            case .warning, .error:
                .tintCaution
            case .critical:
                .tintDanger
            default:
                nil
            }
        case .crash:
            Color.fillDanger.opacity(0.10)
        default:
            nil
        }
    }
}

extension EventLevel {
    var sessionLabel: String {
        description.uppercased()
    }

    var sessionColor: Color {
        switch self {
        case .warning:
            .fillWarning
        case .error:
            .fillDanger
        case .critical:
            .fillDangerStrong
        default:
            .clear
        }
    }

    var sessionChipInk: Color {
        switch self {
        case .warning:
            .textWarning
        case .error:
            .textDanger
        case .critical:
            .textOnCritical
        default:
            .clear
        }
    }

    var sessionChipBackground: Color {
        switch self {
        case .warning:
            Color.fillWarning.opacity(0.14)
        case .error:
            Color.fillDanger.opacity(0.12)
        case .critical:
            .fillDangerStrong
        default:
            .clear
        }
    }
}
