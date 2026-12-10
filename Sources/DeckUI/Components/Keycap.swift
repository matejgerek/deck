import SwiftUI

public struct Keycap: View {
    @Environment(\.colorScheme) private var scheme
    private let key: String
    private let tint: Color?

    public init(_ key: String, tint: Color? = nil) {
        self.key = key
        self.tint = tint
    }

    public var body: some View {
        let palette = Palette.current(scheme)
        let shape = RoundedRectangle(cornerRadius: Radius.keycap, style: .continuous)
        Text(key)
            .font(TypeScale.keycap)
            .foregroundStyle(palette.keycapText)
            .padding(.horizontal, Spacing.keycapHorizontal)
            .frame(minWidth: Metrics.keycapMinWidth, minHeight: Metrics.keycapHeight)
            .background(tint.map { $0.opacity(Metrics.joinKeyTint) } ?? palette.keycapBackground, in: shape)
            .overlay {
                shape.strokeBorder(tint.map { $0.opacity(Metrics.joinKeyBorder) } ?? palette.keycapBorder, lineWidth: Spacing.hairline)
            }
    }
}
