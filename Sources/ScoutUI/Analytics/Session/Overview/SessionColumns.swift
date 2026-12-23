//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct SessionColumns: View {
    @Environment(\.developmentPendingDays) private var pendingDays

    let values: [Int]
    let labels: [String]
    let selection: Int
    let partial: Int?
    let hourly: Bool
    var days: [Date] = []
    let select: (Int) -> Void

    var body: some View {
        let peak = max(values.max() ?? 0, 1)
        let height: CGFloat = hourly ? 156 : 128
        let spacing: CGFloat = values.count == 7 ? 8 : 2
        let pending = DevelopmentDataFill.positions(days: days, values: values, pending: pendingDays)

        VStack(spacing: 4) {
            HStack(alignment: .bottom, spacing: spacing) {
                ForEach(values.indices, id: \.self) { index in
                    Button {
                        withAnimation(.easeOut(duration: 0.2)) { select(index) }
                    } label: {
                        column(index, height: height, peak: peak, pending: pending[index])
                    }
                    .disabled(hourly && index > (partial ?? 23))
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(verbatim: pending[index] != nil ? "\(labels[index]), adding test data" : "\(labels[index]), \(values[index]) sessions"))
                    .accessibilityAddTraits(index == selection ? .isSelected : [])
                }
            }
            .background {
                VStack(spacing: 0) {
                    if hourly {
                        ForEach(0..<4, id: \.self) { _ in
                            Spacer()
                            Separator()
                        }
                    } else {
                        let step = pow(10, floor(log10(Double(peak))))
                        let guide = max(1, Int(floor(Double(peak) / step) * step))
                        Spacer(minLength: 0)
                        Text(verbatim: guide.formatted(.number.locale(Locale(identifier: "en_US")).notation(.compactName)))
                            .font(.monoCaption).foregroundStyle(Color.textMuted)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                        Separator()
                        Color.clear.frame(height: (height - 18) * CGFloat(guide) / CGFloat(peak))
                    }
                }
            }

            HStack(spacing: 0) {
                if values.count == 7 {
                    ForEach(values.indices, id: \.self) { index in
                        Text(verbatim: labels[index]).frame(maxWidth: .infinity)
                    }
                } else {
                    Text(verbatim: labels[0])
                    Spacer()
                    if hourly {
                        Text(verbatim: labels[6])
                        Spacer()
                    }
                    Text(verbatim: labels[values.count / 2])
                    if hourly {
                        Spacer()
                        Text(verbatim: labels[18])
                    }
                    Spacer()
                    Text(verbatim: hourly ? "24:00" : "Today*")
                }
            }
            .font(.monoCaption)
            .foregroundStyle(Color.textMuted)
        }
    }

    private func column(_ index: Int, height: CGFloat, peak: Int, pending: Int?) -> some View {
        VStack(spacing: 2) {
            Spacer(minLength: 0)
            if hourly && selection == index {
                Text(verbatim: values[index].formatted(.count)).font(.monoCaption).fixedSize()
            }

            if let pending {
                PendingDayBar(position: pending)
            } else {
                RoundedRectangle(cornerRadius: 2)
                    .fill(index == selection ? Color.fillSession : Color.lineSubtle)
                    .opacity(index == partial ? 0.6 : 1)
                    .frame(height: values[index] == 0 ? 0 : max(2, (height - 18) * CGFloat(values[index]) / CGFloat(peak)))
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .contentShape(Rectangle())
    }
}
