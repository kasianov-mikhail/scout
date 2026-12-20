//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct RangeStrip<Value: Hashable>: View {
    @Binding var selection: Value

    let ranges: [Value]
    let title: (Value) -> String

    var body: some View {
        ScrollStrip {
            ForEach(ranges, id: \.self) { range in
                Button {
                    selection = range
                } label: {
                    Text(verbatim: title(range))
                        .font(.roundedNumberL)
                        .foregroundStyle(range == selection ? Color.textPrimary : Color.textDisabled)
                }
                .buttonStyle(.solid)
                .accessibilityAddTraits(range == selection ? .isSelected : [])
            }
        }
        .hapticFeedback(.selection, trigger: selection)
    }
}

#Preview {
    RangeStrip(selection: .constant(IncidentRange.week), ranges: IncidentRange.allCases, title: \.title)
        .padding(.vertical)
}
