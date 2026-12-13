import DeckState
import SwiftUI

public struct PlaceChip: View {
    @Environment(\.colorScheme) private var scheme
    private let choice: PlaceChoice

    public init(_ choice: PlaceChoice) {
        self.choice = choice
    }

    public var body: some View {
        let colors = PlacesPalette.current(scheme)
        HStack(spacing: Spacing.s) {
            PlaceIcon(choice.kind)
            Text(choice.title).lineLimit(1)
        }
        .font(TypeScale.placeChip)
        .foregroundStyle(colors.chipText)
        .padding(.horizontal, Spacing.placeChipHorizontal)
        .padding(.vertical, Spacing.placeChipVertical)
        .background(colors.chipBackground, in: Capsule())
        .fixedSize()
    }
}
