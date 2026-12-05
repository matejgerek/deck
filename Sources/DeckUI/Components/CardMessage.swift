import DeckCore
import SwiftUI

struct CardMessage: View {
    @Environment(\.colorScheme) private var scheme
    var text: String
    var fix: HealthFix?
    var retry: (() -> Void)?

    var body: some View {
        let palette = Palette.current(scheme)
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(text).font(TypeScale.body).foregroundStyle(palette.text2)
            if let fix, let url = fix.url {
                Link(fix.title, destination: url).font(TypeScale.body).foregroundStyle(palette.accent)
            } else if let retry {
                Button(fix?.title ?? "Try again", action: retry)
                    .buttonStyle(.plain)
                    .font(TypeScale.body)
                    .foregroundStyle(palette.accent)
            } else if let fix {
                Text(fix.title).font(TypeScale.body).foregroundStyle(palette.text3)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.l)
        .padding(.top, Spacing.xxs)
        .padding(.bottom, Spacing.l)
    }
}
