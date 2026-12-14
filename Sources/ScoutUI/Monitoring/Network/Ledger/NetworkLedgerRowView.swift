//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

enum NetworkLedgerLabel {
    case hour
    case weekday
    case monthDay
    case month

    var formatter: DateFormatter {
        switch self {
        case .hour:
            .networkHourLabel
        case .weekday:
            .networkDayLabel
        case .monthDay:
            .networkMonthDayLabel
        case .month:
            .networkMonthLabel
        }
    }
}

struct NetworkLedgerRowView: View {
    let row: NetworkLedgerRow
    let maxRequests: Int
    let label: NetworkLedgerLabel
    let component: Calendar.Component
    let showsDivider: Bool
    var height: CGFloat = .rowTable

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: .space8) {
                VStack(alignment: .leading, spacing: .space2) {
                    Text(verbatim: label.formatter.string(from: row.date))
                        .font(.weighted(size: 13, weight: row.isCurrent ? .semibold : .regular, design: .monospaced))
                        .lineLimit(1)

                    if let caption {
                        Text(verbatim: caption)
                            .font(.scoutMicro)
                            .foregroundStyle(Color.textMuted)
                    }
                }
                .frame(width: 58, alignment: .leading)

                BarValue(text: row.requests.compact, fraction: fraction, color: .networkTrack, barHeight: 24, minimumWidth: 4)
                    .frame(maxWidth: .infinity)

                Text(verbatim: row.successRate.networkValue)
                    .foregroundStyle(row.successRate.networkColor)
                    .frame(width: 56, alignment: .trailing)

                Text(verbatim: row.p99.networkP99Value)
                    .font(.weighted(size: 13, weight: row.p99.networkP99Weight, design: .monospaced))
                    .foregroundStyle(row.p99.networkP99Color)
                    .frame(width: 64, alignment: .trailing)
            }
            .font(.scoutValue)
            .lineLimit(1)
            .frame(height: height)

            if showsDivider {
                Separator.dashed
            }
        }
        .contentShape(.rect)
    }

    private var caption: String? {
        guard row.isCurrent else {
            return nil
        }

        switch component {
        case .hour:
            return "now"
        case .day:
            return "today"
        case .month:
            return "so far"
        default:
            return nil
        }
    }

    private var fraction: Double {
        maxRequests > 0 ? Double(row.requests) / Double(maxRequests) : 0
    }
}
