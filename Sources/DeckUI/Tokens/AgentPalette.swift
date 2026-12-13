import SwiftUI

public struct AgentPalette: Sendable {
    public var agent: Color
    public var ink: Color
    public var background: Color
    public var border: Color
    public var ring: Color

    public static let dark = AgentPalette(
        agent: Color(hex: 0xB9A2FF),
        ink: Color(hex: 0xD6C8FF),
        background: Color(hex: 0xB9A2FF, alpha: 0.13),
        border: Color(hex: 0xB9A2FF, alpha: 0.55),
        ring: Color(hex: 0xB9A2FF, alpha: 0.30)
    )

    public static let light = AgentPalette(
        agent: Color(hex: 0x6A4BD6),
        ink: Color(hex: 0x5236B8),
        background: Color(hex: 0x6A4BD6, alpha: 0.09),
        border: Color(hex: 0x6A4BD6, alpha: 0.5),
        ring: Color(hex: 0x6A4BD6, alpha: 0.22)
    )

    public static func current(_ scheme: ColorScheme) -> AgentPalette {
        scheme == .dark ? .dark : .light
    }
}
