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

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: .space8) {
                VStack(alignment: .leading, spacing: .space2) {
                    Text(verbatim: label.formatter.string(from: row.date))
                        .font(row.isCurrent ? .monoValueStrong : .monoValue)
                        .lineLimit(1)

                    if let caption {
                        Text(verbatim: caption)
                            .font(.sansMicro)
                            .foregroundStyle(Color.textMuted)
                    }
                }
                .frame(width: 58, alignment: .leading)

                NetworkLedgerValues(requests: row.requests, maxRequests: maxRequests, successRate: row.successRate, p99: row.p99)
            }
            .font(.monoValue)
            .lineLimit(1)
            .frame(height: .rowRegular)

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
}

struct NetworkLedgerValues: View {
    let requests: Int
    let maxRequests: Int
    let successRate: Stability?
    let p99: TimeInterval?

    var body: some View {
        Group {
            BarValue(text: requests.compact, fraction: fraction, color: .surfaceBarIdle, barHeight: 24, minimumWidth: 4)
                .frame(maxWidth: .infinity)

            Text(verbatim: successRate.networkValue)
                .foregroundStyle(successRate.networkColor)
                .frame(width: 56, alignment: .trailing)

            Text(verbatim: p99.networkP99Value)
                .font(p99.networkP99Font)
                .foregroundStyle(p99.networkP99Color)
                .frame(width: 64, alignment: .trailing)
        }
    }

    private var fraction: Double {
        maxRequests > 0 ? Double(requests) / Double(maxRequests) : 0
    }
}
