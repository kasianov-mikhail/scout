//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import SwiftUI

extension CGFloat {
    /// A compact timeline step, one line on the rail: session start and end, app crashed, gaps and transitions between sessions.
    static let rowStep: CGFloat = 36

    /// A dense table row, one line under a column header: day, hour, bucket and retention tables and device columns.
    static let rowTable: CGFloat = 40

    /// A standard row at the 44 pt touch target: event, param, context and detail rows, occurrences and install milestones.
    static let rowRegular: CGFloat = 44

    /// A row with a title and a subtitle on two lines.
    static let rowSubtitle: CGFloat = 56

    /// A row with a title, a subtitle and a bar or a mini chart.
    static let rowChart: CGFloat = 64

    static let rowToday: CGFloat = 73.5
    static let rowStatPeriod: CGFloat = 41
    static let rowAffected: CGFloat = 57
    static let affectedRowSpacing: CGFloat = 33
    static let rowAlertTemplate: CGFloat = 85
    static let rowAddress: CGFloat = 39
    static let rowColumns: CGFloat = 49.5
    static let rowOption: CGFloat = 55
    static let rowWatchCompact: CGFloat = 54
    static let rowAction: CGFloat = 48

    /// A line of 12–13 pt explanatory text.
    static let captionStep: CGFloat = 18

    /// A line of 12–13 pt monospaced code, such as a stack frame or a log line.
    static let codeStep: CGFloat = 20
}
