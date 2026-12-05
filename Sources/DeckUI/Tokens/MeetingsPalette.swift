import SwiftUI

public struct MeetingsPalette: Sendable {
    public var dim: Color
    public var popoverShadow: Color
    public var indicatorBackground: Color
    public var indicatorBorder: Color
    public var indicatorText: Color
    public var indicatorSubtle: Color
    public var onRecord: Color

    public static let dark = MeetingsPalette(
        dim: Color(hex: 0x000000, alpha: 0.35),
        popoverShadow: Color(hex: 0x000000, alpha: 0.45),
        indicatorBackground: Color(hex: 0x0E0F12),
        indicatorBorder: Color(hex: 0xFFFFFF, alpha: 0.12),
        indicatorText: Color(hex: 0xFFFFFF),
        indicatorSubtle: Color(hex: 0xB5BAC4),
        onRecord: Color(hex: 0xFFFFFF)
    )

    public static let light = MeetingsPalette(
        dim: Color(hex: 0x1E232D, alpha: 0.18),
        popoverShadow: Color(hex: 0x000000, alpha: 0.45),
        indicatorBackground: Color(hex: 0x0E0F12),
        indicatorBorder: Color(hex: 0xFFFFFF, alpha: 0.12),
        indicatorText: Color(hex: 0xFFFFFF),
        indicatorSubtle: Color(hex: 0xB5BAC4),
        onRecord: Color(hex: 0xFFFFFF)
    )

    public static func current(_ scheme: ColorScheme) -> MeetingsPalette {
        scheme == .dark ? .dark : .light
    }
}
