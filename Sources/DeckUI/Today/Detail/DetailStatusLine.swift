import SwiftUI

struct DetailStatusLine: View {
    @Environment(\.colorScheme) private var scheme
    let text: String
    let tone: Tone
    let actions: [(key: String, title: String)]

    enum Tone {
        case warn
        case info
    }

    var body: some View {
        let palette = Palette.current(scheme)
        let colour = tone == .warn ? palette.warn : palette.accent
        HStack(spacing: Spacing.l) {
            Text(text).frame(maxWidth: .infinity, alignment: .leading)
            ForEach(actions, id: \.key) { action in
                HStack(spacing: Spacing.s) {
                    Text(action.title).foregroundStyle(palette.text)
                    Keycap(action.key)
                }
            }
        }
        .font(TypeScale.caption)
        .foregroundStyle(colour)
        .padding(.vertical, Spacing.m)
        .padding(.horizontal, Spacing.fieldHorizontal)
        .background(colour.opacity(Metrics.warnTint), in: RoundedRectangle(cornerRadius: Radius.button, style: .continuous))
    }
}
