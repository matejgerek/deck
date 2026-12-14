import DeckState
import SwiftUI

public struct HintBar: View {
    @Environment(\.palette) private var palette
    private let registry: CommandRegistry

    public init(registry: CommandRegistry) {
        self.registry = registry
    }

    public var body: some View {
        HStack(spacing: Spacing.hintGap) {
            ForEach(registry.hints) { command in
                if let key = command.keyLabel {
                    HintItem(key: key, title: command.hintText)
                }
            }
        }
        .font(TypeScale.caption)
        .foregroundStyle(palette.hintText)
        .lineLimit(1)
    }
}
