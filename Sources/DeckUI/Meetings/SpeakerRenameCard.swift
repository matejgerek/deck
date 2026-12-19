import DeckState
import SwiftUI

public struct SpeakerRenameCard: View {
    @Environment(\.click) private var click
    @Environment(\.colorScheme) private var scheme
    @Bindable private var store: MeetingPanelStore
    @FocusState private var isFocused: Bool

    public init(store: MeetingPanelStore) {
        self.store = store
    }

    public var body: some View {
        if store.isRenaming, let speaker = store.renamingSpeaker {
            let palette = Palette.current(scheme)
            let choices = store.renameChoices
            VStack(alignment: .leading, spacing: Spacing.m) {
                Text("Rename \(speaker)")
                    .font(TypeScale.asideTitle)
                    .foregroundStyle(palette.text)
                TextField("Name", text: $store.renameText, prompt: Text("Type a name").foregroundStyle(palette.text3))
                    .textFieldStyle(.plain)
                    .font(TypeScale.transcript)
                    .foregroundStyle(palette.text)
                    .padding(.horizontal, Spacing.l)
                    .frame(height: Metrics.findField)
                    .background(palette.inputBackground, in: RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
                    .focused($isFocused)
                if !choices.isEmpty {
                    ScrollView {
                        VStack(alignment: .leading, spacing: Spacing.xxs) {
                            ForEach(Array(choices.enumerated()), id: \.element) { index, name in
                                choice(name, isSelected: index == min(store.renameChoice, choices.count - 1), palette: palette)
                            }
                        }
                    }
                    .frame(maxHeight: Metrics.renameChoicesMax)
                    .fixedSize(horizontal: false, vertical: true)
                }
                HStack(spacing: Spacing.m) {
                    Spacer()
                    MeetingButton(title: "Cancel", key: "esc") { click("panel.rename.cancel") { store.cancelRename() } }
                    MeetingButton(title: "Rename", key: "↩", style: .primary) { click("panel.rename.commit") { store.commitRename() } }
                }
                .padding(.top, Spacing.xs)
            }
            .modifier(FloatingCard(width: Metrics.confirmWidth, top: Metrics.menuTop, padding: Spacing.menuPadding) {
                click("panel.rename.cancel") { store.cancelRename() }
            })
            .onAppear { isFocused = true }
        }
    }

    private func choice(_ name: String, isSelected: Bool, palette: Palette) -> some View {
        Button { click("panel.rename.pick") { store.rename(to: name) } } label: {
            Text(name)
                .font(TypeScale.paletteItem)
                .foregroundStyle(isSelected ? palette.selectionText : palette.text)
                .padding(.horizontal, Spacing.rowHorizontal)
                .padding(.vertical, Spacing.xs)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    isSelected ? palette.selectionBackground : .clear,
                    in: RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
