import DeckState
import SwiftUI

struct DetailPlace: View {
    @Environment(\.colorScheme) private var scheme
    let choice: PlaceChoice
    let isRinged: Bool

    var body: some View {
        let palette = Palette.current(scheme)
        HStack(spacing: Spacing.m) {
            if choice.kind == .none {
                Text(choice.title).foregroundStyle(palette.text3)
            } else {
                PlaceIcon(choice.kind)
                Text(choice.title).lineLimit(1)
                if let area = choice.area {
                    Text("· \(area)").foregroundStyle(palette.text3).lineLimit(1)
                }
            }
            Spacer(minLength: .zero)
            if isRinged {
                Text("↵ Change").font(TypeScale.caption).foregroundStyle(palette.text2)
            }
        }
    }
}
