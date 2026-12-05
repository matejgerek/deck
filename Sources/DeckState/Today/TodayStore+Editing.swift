import DeckCore
import Foundation

extension TodayStore {
    public func beginEditingTitle() {
        guard editing == nil, let item = selectedItem, !item.isDone else { return }
        guard !isAwaitingCreation(item.id) else {
            actions.say("Still adding it to Things")
            return
        }
        editText = item.todo.title
        editing = .title(item.id)
        focus.area = .today
        focus.push(.todoEditor)
    }

    public func beginNewTodo() {
        guard editing == nil else { return }
        editText = ""
        editing = .newTodo
        focus.area = .today
        focus.push(.todoEditor)
    }

    public func commitEdit() {
        guard let editing else { return }
        let text = editText.trimmingCharacters(in: .whitespacesAndNewlines)
        endEditing()
        switch editing {
        case let .title(id):
            guard !text.isEmpty, currentList?.item(id)?.todo.title != text else { return }
            perform(.rename(text), on: id)
        case .newTodo:
            guard !text.isEmpty else { return }
            create(TodayStore.draft(from: text))
        }
    }

    public func cancelEdit() {
        guard editing != nil else { return }
        endEditing()
    }

    private func endEditing() {
        editing = nil
        editText = ""
        if focus.layer == .todoEditor {
            focus.backOut()
        }
    }

    func create(_ draft: TodoDraft) {
        let local = Todo(id: TodoID("local-\(UUID().uuidString)"), title: draft.title, tags: draft.tags)
        created.append(LocalTodo(todo: local, draft: draft))
        selectedID = local.id
        markFresh(local.id)
        actions.done("Added to Things · Today") { [weak self] in self?.undoCreate(local.id) }
        let provider = provider
        Task { [weak self] in
            guard let self else { return }
            do {
                let realID = try await Deadline.run(within: self.timeout) { try await provider.create(draft) }
                self.confirmCreate(local.id, as: realID)
                await self.refresh()
            } catch {
                BoardLog.state.error("Adding a to-do failed: \(String(describing: error), privacy: .public)")
                self.keepPosition(of: local.id) { self.created.removeAll { $0.todo.id == local.id } }
                self.actions.failed("Couldn't add it to Things") { [weak self] in self?.create(draft) }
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
        actions.say("Undone · removed from Things")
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
                try await Deadline.run(within: self.timeout) { try await provider.apply(.trash, to: id) }
            } catch {
                BoardLog.state.error("Removing a to-do failed: \(String(describing: error), privacy: .public)")
                self.hidden.remove(id)
                self.actions.failed("Couldn't remove it from Things") { [weak self] in self?.trash(id) }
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

    static func draft(from text: String) -> TodoDraft {
        let words = text.split(separator: " ", omittingEmptySubsequences: true)
        let tags = words.filter { $0.hasPrefix("#") && $0.count > 1 }.map { String($0.dropFirst()) }
        let title = words.filter { !($0.hasPrefix("#") && $0.count > 1) }.joined(separator: " ")
        return TodoDraft(title: title.isEmpty ? text : title, when: .today, tags: tags)
    }
}
