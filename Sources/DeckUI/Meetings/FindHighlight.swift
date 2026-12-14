import SwiftUI

enum FindHighlight {
    static func text(_ text: String, needle: String, palette: Palette) -> AttributedString {
        var attributed = AttributedString(text)
        guard !needle.isEmpty else { return attributed }
        var searchStart = attributed.startIndex
        while searchStart < attributed.endIndex,
              let range = attributed[searchStart...].range(of: needle, options: [.caseInsensitive, .diacriticInsensitive]) {
            attributed[range].backgroundColor = palette.selectionBorder
            attributed[range].foregroundColor = palette.selectionText
            searchStart = range.upperBound
        }
        return attributed
    }
}
