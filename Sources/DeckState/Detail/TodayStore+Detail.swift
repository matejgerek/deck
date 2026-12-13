import DeckCore
import Foundation

extension TodayStore {
    public var detailItem: TodayItem? {
        detail.flatMap { currentList?.item($0.todo) }
    }

    public var currentDate: Date { now() }

    public var detailFields: [DetailField] {
        detailItem.map { TodoDetail.fields(for: $0.todo) } ?? []
    }

    public func openDetail() {
        guard detail == nil, editing == nil, let item = selectedItem else { return }
        guard !isAwaitingCreation(item.id) else {
            actions.say("Still adding it")
            return
        }
        detail = TodoDetail(todo: item.id, field: .notes)
        detailOpened = activity.now()
        fieldsActivated = 0
        focus.area = .today
        focus.push(.todoDetail)
    }

    public func openDetail(_ id: TodoID) {
        guard detail?.todo != id else { return }
        if editing != nil { finishEdit() }
        closeDetail()
        select(id)
        openDetail()
    }

    public func closeDetail() {
        guard detail != nil else { return }
        if editing != nil, editing != .newTodo { finishEdit() }
        closeDeadlineMenu()
        if let detail { detailClosed(detail) }
        detail = nil
        focus.remove(.todoDetail)
    }

    func closeDetailIfGone() {
        guard let detail, currentList?.item(detail.todo) == nil else { return }
        if editing?.todo == detail.todo { endEditing() }
        closeDeadlineMenu()
        detailClosed(detail)
        self.detail = nil
        focus.remove(.todoDetail)
    }

    public func moveField(by offset: Int) {
        guard let detail else { return }
        let fields = detailFields
        guard !fields.isEmpty else { return }
        let index = fields.firstIndex(of: detail.field) ?? 0
        self.detail?.field = fields[max(0, min(fields.count - 1, index + offset))]
    }

    public func focusField(_ field: DetailField) {
        guard detail != nil, detailFields.contains(field) else { return }
        detail?.field = field
    }

    public func stepDetail(by offset: Int) {
        guard let current = detail else { return }
        move(by: offset)
        guard let id = selection, id != current.todo else { return }
        detailClosed(current)
        detail = TodoDetail(todo: id, field: .notes)
        detailOpened = activity.now()
        fieldsActivated = 0
    }

    public func activateField() {
        guard let detail, let item = detailItem else { return }
        let todo = item.todo
        fieldsActivated += 1
        if item.isDone, detail.field != .meeting {
            actions.say("Reopen it with ⌘. to change it")
            return
        }
        switch detail.field {
        case .title: beginEditingTitle()
        case .notes: beginNotes(todo)
        case .checklist: beginEditing(.checklistItem(todo.id), text: "")
        case .when:
            if todo.repeats {
                actions.say("It repeats, so its schedule can only change in the to-do app")
            } else {
                beginDefer()
            }
        case .project: beginMove()
        case .deadline: beginDeadline()
        case .tags: beginEditing(.tags(todo.id), text: todo.tags.joined(separator: ", "))
        case .meeting:
            if let reference = MeetingReference.split(todo.notes).reference { openMeeting(reference) }
        }
    }

    public func explainChecklistTick() {
        activity.log("command.refused", p: ["key": .string(KeyShortcut(.space).label), "reason": "unsupported"])
        actions.say("Ticking checklist items isn't possible from here yet · O opens the to-do")
    }

    public func completeFromDetail() {
        guard let id = detail?.todo ?? selection else { return }
        if editing != nil, editing != .newTodo { finishEdit() }
        closeDetail()
        toggleComplete(id)
    }

    private func beginNotes(_ todo: Todo) {
        if let unsaved = unsavedNotes[todo.id] {
            edit(todo.id, TodoEdit(notes: unsaved), properties: [:])
            return
        }
        beginEditing(.notes(todo.id), text: MeetingReference.split(todo.notes).notes)
        notesBase = todo.notes
    }
}
