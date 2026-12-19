import DeckState
import SwiftUI

public struct PlacePickerView: View {
    @Environment(\.click) private var click
    @Environment(\.colorScheme) private var scheme
    @Bindable private var store: PlacePickerStore
    @FocusState private var isFieldFocused: Bool

    public init(store: PlacePickerStore) {
        self.store = store
    }

    public var body: some View {
        if store.isOpen, let request = store.request {
            picker(request, palette: Palette.current(scheme))
        }
    }

    private func picker(_ request: PlaceRequest, palette: Palette) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
        return VStack(spacing: .zero) {
            HStack(spacing: Spacing.l) {
                Text(request.header).font(TypeScale.placeHeader).foregroundStyle(palette.text).fixedSize()
                TextField("Filter", text: $store.query, prompt: Text("Project or area…").foregroundStyle(palette.text3))
                    .textFieldStyle(.plain)
                    .font(TypeScale.placeField)
                    .foregroundStyle(palette.text)
                    .focused($isFieldFocused)
            }
            .padding(.horizontal, Spacing.placeHeaderHorizontal)
            .frame(height: Metrics.placePickerField)
            Rectangle().fill(palette.divider).frame(height: Spacing.hairline)
            list(palette)
            Rectangle().fill(palette.divider).frame(height: Spacing.hairline)
            footer(request, palette: palette)
        }
        .frame(width: Metrics.menuWidth)
        .modifier(PopoverBox())
        .overlay { shape.strokeBorder(palette.selectionBorder, lineWidth: Spacing.hairline) }
        .padding(.top, Metrics.menuTop)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .modifier(ModalBackdrop { click("places.cancel") { store.cancel() } })
        .onAppear { isFieldFocused = true }
    }

    private func list(_ palette: Palette) -> some View {
        let sections = store.sections
        let selected = store.selectedOption?.id
        return ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: .zero) {
                    if let problem = store.problem {
                        Text(problem)
                            .font(TypeScale.placeNote)
                            .foregroundStyle(palette.text3)
                            .padding(.horizontal, Spacing.placeOptionHorizontal)
                            .padding(.vertical, Spacing.placeOptionVertical)
                    }
                    ForEach(sections) { section in
                        if let title = section.title {
                            label(title, palette: palette)
                        } else if sections.count > 1 {
                            Rectangle()
                                .fill(palette.divider)
                                .frame(height: Spacing.hairline)
                                .padding(.vertical, Spacing.placeListPadding)
                                .padding(.horizontal, Spacing.m)
                        }
                        ForEach(section.options) { option in
                            PlaceOptionRow(option: option, isSelected: option.id == selected) {
                                click("places.pick") { store.pick(option) }
                            }
                            .id(option.id)
                        }
                    }
                }
                .padding(Spacing.placeListPadding)
            }
            .scrollIndicators(.never)
            .frame(maxHeight: Metrics.placePickerListMax)
            .fixedSize(horizontal: false, vertical: true)
            .onChange(of: selected) { _, id in
                guard let id else { return }
                proxy.scrollTo(id)
            }
        }
    }

    private func label(_ title: String, palette: Palette) -> some View {
        Text(title.uppercased())
            .font(TypeScale.placeLabel)
            .tracking(TypeScale.placeLabelTracking)
            .foregroundStyle(palette.text3)
            .padding(.horizontal, Spacing.placeOptionHorizontal)
            .padding(.top, Spacing.placeLabelTop)
            .padding(.bottom, Spacing.xs)
    }

    private func footer(_ request: PlaceRequest, palette: Palette) -> some View {
        HStack(spacing: Spacing.hintGap) {
            HintItem(key: "↵", title: request.action)
            HintItem(key: "esc", title: "Cancel")
            Text("Type to filter").foregroundStyle(palette.text3)
            Spacer(minLength: .zero)
        }
        .font(TypeScale.caption)
        .foregroundStyle(palette.hintText)
        .padding(.horizontal, Spacing.placeHeaderHorizontal)
        .padding(.vertical, Spacing.placeFooterVertical)
    }
}
