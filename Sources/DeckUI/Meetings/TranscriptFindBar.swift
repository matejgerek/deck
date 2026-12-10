import DeckState
import SwiftUI

struct TranscriptFindBar: View {
    @Environment(\.colorScheme) private var scheme
    @Bindable var store: MeetingPanelStore
    @FocusState private var isFocused: Bool

    var body: some View {
        let palette = Palette.current(scheme)
        let shape = RoundedRectangle(cornerRadius: Radius.field, style: .continuous)
        HStack(spacing: Spacing.m) {
            Image(systemName: "magnifyingglass").foregroundStyle(palette.text2)
            TextField("Find", text: $store.findQuery, prompt: Text("Find in transcript").foregroundStyle(palette.text3))
                .textFieldStyle(.plain)
                .foregroundStyle(palette.text)
                .focused($isFocused)
                .onExitCommand { store.closeFind() }
            Text(count).foregroundStyle(palette.text3).monospacedDigit()
            Keycap("↵")
            Keycap("⇧↵")
            Keycap("esc")
        }
        .font(TypeScale.note)
        .padding(.horizontal, Spacing.l)
        .frame(height: Metrics.findField)
        .background(palette.inputBackground, in: shape)
        .overlay { shape.strokeBorder(palette.buttonBorder, lineWidth: Spacing.hairline) }
        .onAppear { isFocused = true }
    }

    private var count: String {
        guard !store.findNeedle.isEmpty else { return "" }
        let matches = store.findMatches
        guard !matches.isEmpty else { return "No matches" }
        return "\(min(store.findMatch, matches.count - 1) + 1) of \(matches.count)"
    }
}
