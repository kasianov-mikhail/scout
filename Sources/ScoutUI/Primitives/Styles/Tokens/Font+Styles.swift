//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import SwiftUI

#if os(iOS)
    import UIKit
#else
    import AppKit
#endif

extension Font {
    static func book(size: CGFloat, design: Font.Design = .default) -> Font {
        #if os(iOS)
            let weight = UIFont.Weight(rawValue: 0.12)
            switch design {
            case .monospaced:
                return Font(UIFont.monospacedSystemFont(ofSize: size, weight: weight))
            case .rounded, .serif:
                let base = UIFont.systemFont(ofSize: size, weight: weight)
                let systemDesign: UIFontDescriptor.SystemDesign = design == .rounded ? .rounded : .serif
                let descriptor = base.fontDescriptor.withDesign(systemDesign) ?? base.fontDescriptor
                return Font(UIFont(descriptor: descriptor, size: size))
            default:
                return Font(UIFont.systemFont(ofSize: size, weight: weight))
            }
        #else
            let weight = NSFont.Weight(rawValue: 0.12)
            switch design {
            case .monospaced:
                return Font(NSFont.monospacedSystemFont(ofSize: size, weight: weight))
            case .rounded, .serif:
                let base = NSFont.systemFont(ofSize: size, weight: weight)
                let systemDesign: NSFontDescriptor.SystemDesign = design == .rounded ? .rounded : .serif
                let descriptor = base.fontDescriptor.withDesign(systemDesign) ?? base.fontDescriptor
                return Font(NSFont(descriptor: descriptor, size: size) ?? base)
            default:
                return Font(NSFont.systemFont(ofSize: size, weight: weight))
            }
        #endif
    }
}

extension Font {
    static let sansTitle = Font.system(size: 17, weight: .semibold)
    static let sansBody = Font.book(size: 17)
    static let sansSection = Font.system(size: 16, weight: .bold)
    static let sansSubheadline = Font.system(size: 16, weight: .semibold)
    static let sansRow = Font.book(size: 15)
    static let sansRowStrong = Font.system(size: 15, weight: .semibold)
    static let sansCaption = Font.book(size: 13)
    static let sansCaptionStrong = Font.system(size: 13, weight: .semibold)
    static let sansLabelCaps = Font.system(size: 11, weight: .semibold)
    static let sansBadge = Font.system(size: 11, weight: .bold)
    static let sansMicro = Font.book(size: 11)
    static let sansHeadline = Font.system(size: 28, weight: .bold)

    static let monoNavEvent = Font.system(size: 17, weight: .semibold, design: .monospaced)
    static let monoEventName = Font.book(size: 16, design: .monospaced)
    static let monoRow = Font.book(size: 15, design: .monospaced)
    static let monoRowStrong = Font.system(size: 15, weight: .semibold, design: .monospaced)
    static let monoValue = Font.book(size: 13, design: .monospaced)
    static let monoValueStrong = Font.system(size: 13, weight: .semibold, design: .monospaced)
    static let monoLabel = Font.system(size: 11, weight: .bold, design: .monospaced)
    static let monoCaption = Font.book(size: 11, design: .monospaced)
    static let monoCaptionStrong = Font.system(size: 11, weight: .semibold, design: .monospaced)

    static let roundedNumberXL = Font.system(size: 34, weight: .bold, design: .rounded)
    static let roundedNumberL = Font.system(size: 28, weight: .bold, design: .rounded)
    static let roundedNumberM = Font.system(size: 24, weight: .bold, design: .rounded)
    static let roundedNumberS = Font.system(size: 20, weight: .bold, design: .rounded)
}
