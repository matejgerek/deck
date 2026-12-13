import DeckCore
import Foundation

extension TodayStore {
    public var isEditorFrontmost: Bool {
        editing != nil && focus.layer == .todoEditor
    }

    public func placeChoice(for todo: Todo) -> PlaceChoice {
        places?.choice(for: todo) ?? PlaceChoice.fallback(for: todo)
    }

    public func beginMove() {
        guard deferMenu == nil, deadlineMenu == nil, editing == nil, let picker = places, !picker.isOpen,
              let item = detailItem ?? selectedItem else { return }
        guard item.todo.kind == .todo else {
            actions.say("Projects move to an area in Things")
            return
        }
        guard !item.isDone else {
            actions.say("That to-do is already done")
            return
        }
        guard !isAwaitingCreation(item.id) else {
            actions.say("Still adding it")
            return
        }
        let id = item.id
        if detail != nil { focusField(.project) }
        focus.area = .today
        picker.open("Move to", action: "Move", current: item.todo.place) { [weak self] choice in
            self?.move(id, toChoice: choice)
        }
    }

    public func attachPlaces(_ picker: PlacePickerStore, in registry: CommandRegistry) {
        places = picker
        let canMove: @MainActor () -> Bool = { [weak self] in
            guard let self, self.places != nil, let item = self.selectedItem else { return false }
            return !item.isDone && item.todo.kind == .todo
        }
        registry.register([
            Command(
                id: CommandID("today.move"),
                title: "Move to a project or area",
                shortcut: KeyShortcut(.character("m")),
                area: .today,
                showsInHints: true,
                hintTitle: "Move",
                isAvailable: canMove,
                perform: { [weak self] in self?.beginMove() }
            ),
        ], after: CommandID("today.detail"))
        registry.register([
            Command(
                id: CommandID("today.detail.move"),
                title: "Move to a project or area",
                shortcut: KeyShortcut(.character("m")),
                layer: .todoDetail,
                showsInHints: true,
                hintTitle: "Move",
                isAvailable: { [weak self] in
                    guard let self, self.places != nil, let item = self.detailItem else { return false }
                    return !item.isDone && item.todo.kind == .todo
                },
                perform: { [weak self] in self?.beginMove() }
            ),
        ], after: CommandID("today.detail.defer"))
    }

    func noticePlaceToken(after previous: String) {
        guard editing == .newTodo, !keepsPlaceToken, let picker = places, !picker.isOpen,
              let token = PlaceToken.typed(editText, after: previous) else { return }
        let typed = editText
        editText = token.text
        picker.open(
            "Add to",
            action: "Choose",
            current: newTodoPlace?.place ?? .noProjectOrArea,
            filter: token.filter,
            onPick: { [weak self] choice in
                self?.newTodoPlace = choice.place == .noProjectOrArea ? nil : choice
            },
            onCancel: { [weak self] in
                guard let self, self.editing == .newTodo else { return }
                self.keepsPlaceToken = true
                self.editText = typed
                self.keepsPlaceToken = false
            }
        )
    }

    private func move(_ id: TodoID, toChoice choice: PlaceChoice) {
        guard let item = currentList?.item(id) else { return }
        guard item.todo.place.ignoringHeading != choice.place else {
            actions.say("It's already in \(choice.title)")
            return
        }
        move(id, to: choice.place, title: choice.moveTitle)
    }
}
