import DeckCore
import Foundation

extension TodayStore {
    public func beginEditingTitle() {
        guard editing == nil, let item = selectedItem, !item.isDone else { return }
        guard !isAwaitingCreation(item.id) else {
            actions.say("Still adding it")
            return
        }
        beginEditing(.title(item.id), text: item.todo.title)
    }

    public func beginNewTodo() {
        guard editing == nil, detail == nil else { return }
        beginEditing(.newTodo, text: "")
    }

    func beginEditing(_ kind: TodoEditing, text: String) {
        editText = text
        editing = kind
        focus.area = .today
        focus.push(.todoEditor)
    }

    public func commitEdit() {
        guard let editing else { return }
        switch editing {
        case let .checklistItem(id):
            let text = editText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else {
                endEditing()
                return
            }
            editText = ""
            edit(id, TodoEdit(appendChecklist: [text]), properties: [:])
        default:
            finishEdit()
        }
    }

    public func finishEdit() {
        guard let editing else { return }
        let raw = editText
        let place = newTodoPlace
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if case let .notes(id) = editing {
            saveNotes(raw, of: id)
            return
        }
        endEditing(cancelled: editing == .newTodo && text.isEmpty)
        switch editing {
        case let .title(id):
            guard !text.isEmpty, currentList?.item(id)?.todo.title != text else { return }
            edit(id, TodoEdit(title: text), properties: [:])
        case .newTodo:
            capture(text, place: place)
        case let .tags(id):
            let tags = TodayStore.tags(from: text)
            guard let current = currentList?.item(id)?.todo.tags, current != tags else { return }
            edit(id, TodoEdit(tags: tags), properties: [:])
        case let .checklistItem(id):
            guard !text.isEmpty else { return }
            edit(id, TodoEdit(appendChecklist: [text]), properties: [:])
        case .notes:
            break
        }
    }

    public func cancelEdit() {
        guard let editing else { return }
        if editing == .newTodo {
            endEditing(cancelled: true)
        } else {
            finishEdit()
        }
    }

    private func saveNotes(_ text: String, of id: TodoID) {
        guard let todo = currentList?.item(id)?.todo else {
            endEditing()
            return
        }
        let reference = MeetingReference.split(notesBase ?? todo.notes).reference
        let body = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let notes = reference?.joined(to: body) ?? body
        guard notes.count <= TodayStore.notesLimit else {
            actions.say("Notes can be up to 10,000 characters")
            return
        }
        let conflict = notesChangedElsewhere
        endEditing()
        guard notes != todo.notes.trimmingCharacters(in: .whitespacesAndNewlines) else { return }
        edit(id, TodoEdit(notes: notes), properties: ["notes_conflict": .bool(conflict)])
    }

    public func useTheirNotes() {
        guard case let .notes(id)? = editing, let todo = currentList?.item(id)?.todo else { return }
        editText = MeetingReference.split(todo.notes).notes
        notesBase = todo.notes
    }

    public var notesChangedElsewhere: Bool {
        guard case let .notes(id)? = editing, let base = notesBase, let todo = currentList?.item(id)?.todo else { return false }
        return todo.notes != base
    }

    func endEditing(cancelled: Bool = false) {
        editing = nil
        editText = ""
        newTodoPlace = nil
        notesBase = nil
        focus.remove(.todoEditor, cancelled: cancelled)
    }

    public func capture(_ text: String, place: PlaceChoice? = nil) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        focus.area = .today
        create(TodayStore.draft(from: text, place: place?.place), selecting: true, placeTitle: place?.moveTitle)
    }

    func markFresh(_ id: TodoID) {
        fresh.insert(id)
        let span = timing.fresh
        Task { [weak self] in
            try? await Task.sleep(for: span)
            guard let self else { return }
            self.fresh.remove(id)
            if let realID = self.created.first(where: { $0.todo.id == id })?.realID ?? self.settledCreates[id] {
                self.fresh.remove(realID)
            }
        }
    }

    public static let notesLimit = 10_000

    static func draft(from text: String, place: TodoPlace? = nil) -> TodoDraft {
        let words = text.split(separator: " ", omittingEmptySubsequences: true)
        let tags = words.filter { $0.hasPrefix("#") && $0.count > 1 }.map { String($0.dropFirst()) }
        let title = words.filter { !($0.hasPrefix("#") && $0.count > 1) }.joined(separator: " ")
        return TodoDraft(title: title.isEmpty ? text : title, when: .anytime, tags: tags, place: place)
    }

    static func tags(from text: String) -> [String] {
        var seen = Set<String>()
        return text.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .map { $0.hasPrefix("#") ? String($0.dropFirst()) : $0 }
            .filter { !$0.isEmpty && seen.insert($0.lowercased()).inserted }
    }
}
