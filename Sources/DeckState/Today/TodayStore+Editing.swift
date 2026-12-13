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
            perform(.appendChecklist([text]), on: id)
        default:
            finishEdit()
        }
    }

    public func finishEdit() {
        guard let editing else { return }
        let raw = editText
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if case let .notes(id) = editing {
            saveNotes(raw, of: id)
            return
        }
        endEditing()
        switch editing {
        case let .title(id):
            guard !text.isEmpty, currentList?.item(id)?.todo.title != text else { return }
            perform(.rename(text), on: id)
        case .newTodo:
            capture(text)
        case let .tags(id):
            let tags = TodayStore.tags(from: text)
            guard let current = currentList?.item(id)?.todo.tags, current != tags else { return }
            perform(.tags(tags), on: id)
        case let .checklistItem(id):
            guard !text.isEmpty else { return }
            perform(.appendChecklist([text]), on: id)
        case .notes:
            break
        }
    }

    public func cancelEdit() {
        guard let editing else { return }
        if editing == .newTodo {
            endEditing()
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
        endEditing()
        guard notes != todo.notes.trimmingCharacters(in: .whitespacesAndNewlines) else { return }
        perform(.notes(notes), on: id)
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

    func endEditing() {
        editing = nil
        editText = ""
        notesBase = nil
        focus.remove(.todoEditor)
    }

    public func capture(_ text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        focus.area = .today
        create(TodayStore.draft(from: text))
    }

    func create(_ draft: TodoDraft) {
        let local = Todo(id: TodoID("local-\(UUID().uuidString)"), title: draft.title, tags: draft.tags)
        created.append(LocalTodo(todo: local, draft: draft))
        selectedID = local.id
        picksDoneRow = false
        markFresh(local.id)
        actions.done("Added to Today") { [weak self] in self?.undoCreate(local.id) }
        let provider = provider
        Task { [weak self] in
            guard let self else { return }
            do {
                let realID = try await Deadline.run(within: self.writeTimeout) { try await provider.create(draft) }
                self.confirmCreate(local.id, as: realID)
                await self.refresh()
            } catch {
                StateLog.state.error("Adding a to-do failed: \(String(describing: error), privacy: .public)")
                self.keepPosition(of: local.id) { self.created.removeAll { $0.todo.id == local.id } }
                self.actions.failed("Couldn't add it") { [weak self] in self?.create(draft) }
            }
        }
    }

    private func confirmCreate(_ localID: TodoID, as realID: TodoID) {
        guard let index = created.firstIndex(where: { $0.todo.id == localID }) else { return }
        created[index].realID = realID
        created[index].createdAt = now()
        if created[index].isUndone {
            trash(realID)
            return
        }
        if selectedID == localID { selectedID = realID }
        if fresh.remove(localID) != nil { fresh.insert(realID) }
    }

    private func undoCreate(_ localID: TodoID) {
        guard let index = created.firstIndex(where: { $0.todo.id == localID }) else { return }
        created[index].isUndone = true
        actions.say("Undone · removed")
        if let realID = created[index].realID {
            trash(realID)
        }
    }

    private func trash(_ id: TodoID) {
        hidden.insert(id)
        let provider = provider
        Task { [weak self] in
            guard let self else { return }
            do {
                _ = try await Deadline.run(within: self.writeTimeout) { try await provider.apply(.trash, to: id) }
            } catch {
                StateLog.state.error("Removing a to-do failed: \(String(describing: error), privacy: .public)")
                self.hidden.remove(id)
                self.actions.failed("Couldn't remove it") { [weak self] in self?.trash(id) }
            }
        }
    }

    private func markFresh(_ id: TodoID) {
        fresh.insert(id)
        let span = timing.fresh
        Task { [weak self] in
            try? await Task.sleep(for: span)
            guard let self else { return }
            self.fresh.remove(id)
            if let realID = self.created.first(where: { $0.todo.id == id })?.realID {
                self.fresh.remove(realID)
            }
        }
    }

    public static let notesLimit = 10_000

    static func draft(from text: String) -> TodoDraft {
        let words = text.split(separator: " ", omittingEmptySubsequences: true)
        let tags = words.filter { $0.hasPrefix("#") && $0.count > 1 }.map { String($0.dropFirst()) }
        let title = words.filter { !($0.hasPrefix("#") && $0.count > 1) }.joined(separator: " ")
        return TodoDraft(title: title.isEmpty ? text : title, when: .today, tags: tags)
    }

    static func tags(from text: String) -> [String] {
        var seen = Set<String>()
        return text.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .map { $0.hasPrefix("#") ? String($0.dropFirst()) : $0 }
            .filter { !$0.isEmpty && seen.insert($0.lowercased()).inserted }
    }
}
