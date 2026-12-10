import SwiftUI

struct SelectionStyle {
    var background: Color
    var border: Color
    var text: Color

    init(palette: Palette, focus: ColumnFocus) {
        if focus == .unfocused {
            background = palette.selectionDimBackground
            border = .clear
            text = palette.text
        } else {
            background = palette.selectionBackground
            border = palette.selectionBorder
            text = palette.selectionText
        }
    }
}
