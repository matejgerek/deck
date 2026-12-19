import DeckCore
import DeckState
import SwiftUI

public struct CommandPalette: View {
    @Environment(\.click) private var click
    @Environment(\.colorScheme) private var scheme
    @Environment(\.overlayTop) private var overlayTop
    @Environment(\.appearsActive) private var appearsActive
    @Bindable private var store: PaletteStore
    @FocusState private var isFieldFocused: Bool
    private let now: () -> Date

    public init(store: PaletteStore, now: @escaping () -> Date = { Date() }) {
        self.store = store
        self.now = now
    }

    public var body: some View {
        if store.isOpen {
            palette(Palette.current(scheme))
        }
    }

    private func palette(_ palette: Palette) -> some View {
        VStack(spacing: .zero) {
            HStack(spacing: Spacing.xl) {
                Image(systemName: "magnifyingglass")
                    .font(TypeScale.paletteField)
                    .foregroundStyle(palette.text2)
                    .frame(width: Metrics.paletteIcon)
                ZStack(alignment: .leading) {
                    TextField(
                        "Command",
                        text: $store.query,
                        prompt: Text("Type a command, search, or capture a to-do").foregroundStyle(palette.text3)
                    )
                    .textFieldStyle(.plain)
                    .font(TypeScale.paletteField)
                    .foregroundStyle(palette.text)
                    .focused($isFieldFocused)
                    if let place = store.place {
                        HStack(spacing: Spacing.s) {
                            Text(store.query).font(TypeScale.paletteField).lineLimit(1).fixedSize().hidden()
                            PlaceChip(place)
                        }
                        .allowsHitTesting(false)
                    }
                }
                Keycap("esc")
            }
            .padding(.horizontal, Spacing.paletteHorizontal)
            .frame(height: Metrics.paletteField)
            Rectangle().fill(palette.divider).frame(height: Spacing.hairline)
            list(palette)
        }
        .modifier(PopoverBox())
        .frame(width: Metrics.centreColumn)
        .padding(.top, overlayTop)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .modifier(ModalBackdrop { click("palette.close") { store.close() } })
        .onAppear { focusField() }
        .onChange(of: store.isFrontmost) { _, isFrontmost in
            if isFrontmost { focusField() }
        }
        .onChange(of: appearsActive) { _, isActive in
            if isActive, store.isFrontmost { focusField() }
        }
    }

    // Setting focus while the field is being inserted can be dropped, and a stale true makes later sets no-ops.
    private func focusField() {
        isFieldFocused = false
        Task { @MainActor in
            await Task.yield()
            isFieldFocused = true
        }
    }

    private func list(_ palette: Palette) -> some View {
        let items = store.items
        let selected = store.selectedItem?.id
        let moment = now()
        return ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        if index == 0 || items[index - 1].group != item.group {
                            header(item.group.title, palette: palette)
                        }
                        Button {
                            click("palette.pick") { store.run(item) }
                        } label: {
                            PaletteRow(item: item, isSelected: item.id == selected, now: moment)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .id(item.id)
                    }
                    if let problem = store.searchProblem {
                        note(problem, color: palette.text3)
                    }
                }
                .padding(Spacing.s)
            }
            .scrollIndicators(.never)
            .frame(maxHeight: Metrics.paletteListMax)
            .fixedSize(horizontal: false, vertical: true)
            .onChange(of: selected) { _, id in
                guard let id else { return }
                proxy.scrollTo(id)
            }
        }
    }

    private func header(_ title: String, palette: Palette) -> some View {
        Text(title.uppercased())
            .font(TypeScale.label)
            .tracking(TypeScale.labelTracking)
            .foregroundStyle(palette.text3)
            .padding(.horizontal, Spacing.xl)
            .padding(.top, Spacing.m)
            .padding(.bottom, Spacing.xs)
    }

    private func note(_ text: String, color: Color) -> some View {
        Text(text)
            .font(TypeScale.note)
            .foregroundStyle(color)
            .padding(.horizontal, Spacing.xl)
            .padding(.vertical, Spacing.xs)
    }
}
