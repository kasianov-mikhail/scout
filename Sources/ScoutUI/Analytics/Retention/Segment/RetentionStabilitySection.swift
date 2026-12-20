//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Scout
import SwiftUI

struct RetentionStabilitySection: View {
    let crash: RetentionIncidentValue
    let hang: RetentionIncidentValue

    var body: some View {
        HStack(spacing: 0) {
            stat(value: crash)
            Separator(axis: .vertical)

            stat(value: hang)
                .padding(.leading, .space12)
        }
    }

    private func stat(value: RetentionIncidentValue) -> some View {
        VStack(alignment: .leading, spacing: .space2) {
            HStack(alignment: .firstTextBaseline, spacing: .space6) {
                Text(verbatim: value.rateLabel)
                    .font(.roundedNumberL)
                    .foregroundStyle(value.color)

                Text(verbatim: value.countLabel)
                    .font(.sansCaption)
                    .foregroundStyle(Color.textMuted)
            }
            .frame(height: 31)

            Text(verbatim: value.subtitle)
                .font(.sansCaption)
                .foregroundStyle(Color.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview {
    let cohort = RetentionCohort.samples[0]
    let segment = cohort.segments[2]
    let detail = RetentionSegmentDetail(segment: segment, cohort: cohort, cohorts: .samples, now: Date())

    ScrollView {
        LazyVStack(alignment: .leading, spacing: 0) {
            RetentionStabilitySection(crash: detail.crash, hang: detail.hang)
        }
        .padding(.horizontal, .spaceGutter)
    }
    .scrollIndicators(.hidden)
}
