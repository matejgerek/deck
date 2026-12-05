import SwiftUI

public struct Tag: View {
    @Environment(\.colorScheme) private var scheme
    private let text: String

    public init(_ text: String) {
        self.text = text
    }

    public var body: some View {
        let palette = Palette.current(scheme)
        Text(text)
            .font(TypeScale.meta)
            .foregroundStyle(palette.tagText)
            .padding(.horizontal, Spacing.tagHorizontal)
            .padding(.vertical, Spacing.hairline)
            .background(palette.tagBackground, in: Capsule())
    }
}
