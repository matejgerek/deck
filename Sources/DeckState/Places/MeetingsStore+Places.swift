import DeckCore
import Foundation

extension MeetingsStore {
    public func choosePlace(for suggestions: [SuggestedTodo], from meeting: Meeting) {
        let pending = suggestions.filter { display($0) == .pending }
        guard let picker = places, !picker.isOpen, !pending.isEmpty else { return }
        let ids = pending.map(\.id)
        let chosen = Set(ids.map { chosenPlaces[$0]?.place ?? .noProjectOrArea })
        picker.open("Add to", action: "Choose", current: chosen.count == 1 ? chosen.first : nil) { [weak self] choice in
            guard let self else { return }
            for id in ids {
                self.chosenPlaces[id] = choice.place == .noProjectOrArea ? nil : choice
            }
        }
    }

    public func choosePlaceForSelected() {
        guard let selected = selectedSuggestion else { return }
        choosePlace(for: [selected.suggestion], from: selected.meeting)
    }

    public func choosePlaceForSelectedGroup() {
        guard let group = selectedGroup else { return }
        choosePlace(for: group.suggestions, from: group.meeting)
    }

    public func attachPlaces(_ picker: PlacePickerStore, panel: MeetingPanelStore, in registry: CommandRegistry) {
        places = picker
        let hasPicker: @MainActor () -> Bool = { [weak self] in self?.places != nil }
        registry.register([
            Command(
                id: CommandID("meetings.suggestion.place"),
                title: "Choose a project for the suggested to-do",
                shortcut: KeyShortcut(.character("m")),
                area: .meetings,
                showsInHints: true,
                hintTitle: "Project",
                isAvailable: { [weak self] in hasPicker() && self?.selectedSuggestion != nil },
                perform: { [weak self] in self?.choosePlaceForSelected() }
            ),
            Command(
                id: CommandID("meetings.suggestion.placeAll"),
                title: "Choose a project for all suggested to-dos",
                shortcut: KeyShortcut(.character("m"), modifiers: .shift),
                area: .meetings,
                showsInHints: true,
                hintTitle: "Project for all",
                isAvailable: { [weak self] in hasPicker() && (self?.selectedGroup?.pending ?? 0) > 0 },
                perform: { [weak self] in self?.choosePlaceForSelectedGroup() }
            ),
        ], after: CommandID("meetings.addAll"))
        registry.register([
            Command(
                id: CommandID("panel.place"),
                title: "Choose a project for the suggested to-do",
                shortcut: KeyShortcut(.character("m")),
                layer: .meeting,
                showsInHints: true,
                hintTitle: "Project",
                isAvailable: { [weak panel] in hasPicker() && panel?.selectedPendingSuggestion != nil },
                perform: { [weak panel] in panel?.choosePlaceForSelected() }
            ),
            Command(
                id: CommandID("panel.placeAll"),
                title: "Choose a project for all suggested to-dos",
                shortcut: KeyShortcut(.character("m"), modifiers: .shift),
                layer: .meeting,
                showsInHints: true,
                hintTitle: "Project for all",
                isAvailable: { [weak panel] in hasPicker() && (panel?.pendingCount ?? 0) > 0 },
                perform: { [weak panel] in panel?.choosePlaceForAll() }
            ),
        ], after: CommandID("panel.addAll"))
    }
}
