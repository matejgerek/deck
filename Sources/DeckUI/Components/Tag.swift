import SwiftUI

public struct Tag: View {
    @Environment(\.palette) private var palette
    private let text: String

    public init(_ text: String) {
        self.text = text
    }

    public var body: some View {
        Text(text)
            .font(TypeScale.meta)
            .foregroundStyle(palette.tagText)
            .padding(.horizontal, Spacing.tagHorizontal)
            .padding(.vertical, Spacing.hairline)
            .background(palette.tagBackground, in: Capsule())
    }
}
