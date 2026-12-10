import SwiftUI

struct PillHint: View {
    var keys: [String]
    var text: String
    var tint: Color

    var body: some View {
        HStack(spacing: Spacing.s) {
            ForEach(keys, id: \.self) { Keycap($0) }
            Text(text)
        }
        .foregroundStyle(tint)
        .padding(.horizontal, Spacing.pillHintHorizontal)
        .frame(height: Metrics.compactButton)
        .background(Palette.dark.buttonBackground, in: Capsule())
    }
}
