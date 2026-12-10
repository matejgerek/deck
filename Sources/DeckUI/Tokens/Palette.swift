import SwiftUI

public struct Palette: Sendable {
    public var scrim: Color
    public var text: Color
    public var text2: Color
    public var text3: Color
    public var card: Color
    public var cardBorder: Color
    public var shadow: Color
    public var selectionBackground: Color
    public var selectionBorder: Color
    public var selectionText: Color
    public var selectionDimBackground: Color
    public var keycapBackground: Color
    public var keycapBorder: Color
    public var keycapText: Color
    public var tagBackground: Color
    public var tagText: Color
    public var hot: Color
    public var accent: Color
    public var ok: Color
    public var record: Color
    public var recordText: Color
    public var warn: Color
    public var buttonBackground: Color
    public var buttonBorder: Color
    public var primaryBackground: Color
    public var primaryText: Color
    public var popover: Color
    public var inputBackground: Color
    public var divider: Color
    public var checkbox: Color
    public var check: Color
    public var checkInk: Color
    public var nowBackground: Color
    public var hintText: Color

    public static func current(_ scheme: ColorScheme) -> Palette {
        scheme == .dark ? .dark : .light
    }
}
