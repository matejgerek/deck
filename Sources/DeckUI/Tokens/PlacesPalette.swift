import SwiftUI

public struct PlacesPalette: Sendable {
    public var chipBackground: Color
    public var chipText: Color

    public static let dark = PlacesPalette(
        chipBackground: Color(hex: 0x6E9BFF, alpha: 0.18),
        chipText: Color(hex: 0xC9D8FF)
    )

    public static let light = PlacesPalette(
        chipBackground: Color(hex: 0x2F5BD3, alpha: 0.12),
        chipText: Color(hex: 0x1F3F99)
    )

    public static func current(_ scheme: ColorScheme) -> PlacesPalette {
        scheme == .dark ? .dark : .light
    }
}
