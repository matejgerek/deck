import DeckCore
import Foundation

extension TodayStore {
    @discardableResult
    public func create(_ draft: TodoDraft) -> (id: TodoID?, outcome: IntentOutcome) {
        let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return (nil, .refused("A to-do needs a title")) }
        var draft = draft
        draft.title = title
        let id = create(draft, selecting: false)
        let place = draft.when == .today ? "Now" : draft.when == .evening ? "This Evening" : draft.when.label()
        return (id, .ok("Added to \(place): \(title)"))
    }

    public func realID(for localID: TodoID) -> TodoID? {
        created.first { $0.todo.id == localID }?.realID ?? settledCreates[localID]
    }

    public func confirmedID(of localID: TodoID) async -> TodoID? {
        guard let local = created.first(where: { $0.todo.id == localID }) else {
            if let settled = settledCreates[localID] { return settled }
            return localID.rawValue.hasPrefix(Self.localPrefix) ? nil : localID
        }
        if let realID = local.realID { return realID }
        return await withCheckedContinuation { continuation in
            confirmations[localID, default: []].append(continuation)
        }
    }

    @discardableResult
    func create(_ draft: TodoDraft, selecting: Bool, placeTitle: String? = nil) -> TodoID {
        var local = Todo(
            id: TodoID(Self.localPrefix + UUID().uuidString),
            title: draft.title,
            isEvening: draft.when == .evening,
            tags: draft.tags,
            deadline: draft.deadline,
            when: draft.when == .today || draft.when == .evening ? draft.when : nil,
            created: now()
        )
        if let place = draft.place {
            local = TodoChange.move(place, title: placeTitle).applied(to: local)
        }
        let corr = activity.correlation()
        created.append(LocalTodo(todo: local, draft: draft, corr: corr))
        if selecting {
            selectedID = local.id
            picksDoneRow = false
            picksOlderRow = false
        }
        markFresh(local.id)
        activity.log(
            "todo.created",
            target: .todo(local.id),
            outcome: .pending,
            corr: corr,
            label: draft.title,
            p: createdProperties(draft)
        )
        actions.done("Added to Open work", event: "todo.created", corr: corr) { [weak self] in self?.undoCreate(local.id) }
        let provider = provider
        let started = activity.now()
        Task { [weak self] in
            guard let self else { return }
            do {
                let realID = try await Deadline.run(within: self.writeTimeout) { try await provider.create(draft) }
                let elapsed = self.activity.milliseconds(since: started)
                self.activity.log(
                    "todo.write_settled", .attention, target: .todo(realID), outcome: .ok, ms: elapsed,
                    corr: corr, label: draft.title, p: ["mutation": "create", "confirm_ms": .int(elapsed)]
                )
                self.confirmCreate(local.id, as: realID)
                await self.refresh()
            } catch {
                StateLog.state.error("Adding a to-do failed: \(String(describing: error), privacy: .public)")
                self.activity.log(
                    "todo.write_settled", .attention, target: .todo(local.id), outcome: ActivityError.outcome(error),
                    ms: self.activity.milliseconds(since: started), corr: corr,
                    p: ["mutation": "create", "error": .string(ActivityError.code(error))]
                )
                self.resumeConfirmations(of: local.id, with: nil)
                self.keepPosition(of: local.id) { self.created.removeAll { $0.todo.id == local.id } }
                self.actions.failed("Couldn't add it", event: "todo.created") { [weak self] in
                    self?.create(draft, selecting: selecting, placeTitle: placeTitle)
                }
            }
        }
        return local.id
    }

    private func createdProperties(_ draft: TodoDraft) -> [String: ActivityValue] {
        let via: String = switch ActivityOrigin.current?.source {
        case .palette?: "palette"
        case .mcp?: "mcp"
        case .voice?: "voice"
        case .external?: "external"
        default: "inline"
        }
        var properties: [String: ActivityValue] = [
            "via": .string(via),
            "tag_count": .int(draft.tags.filter { !TodayItem.isEstimate($0) }.count),
            "has_estimate": .bool(draft.tags.contains(where: TodayItem.isEstimate)),
            "has_deadline": .bool(draft.deadline != nil),
            "when": .string(draft.when.activityOption),
        ]
        switch draft.place {
        case let .project(id, _)?: properties["project_id"] = .string(id.rawValue)
        case let .area(id)?: properties["area_id"] = .string(id.rawValue)
        case .noProjectOrArea?, nil: break
        }
        return properties
    }

    private func confirmCreate(_ localID: TodoID, as realID: TodoID) {
        resumeConfirmations(of: localID, with: realID)
        guard let index = created.firstIndex(where: { $0.todo.id == localID }) else { return }
        created[index].realID = realID
        created[index].createdAt = now()
        settledCreates[localID] = realID
        if created[index].isUndone {
            trash(realID)
            return
        }
        if selectedID == localID { selectedID = realID }
        if fresh.remove(localID) != nil { fresh.insert(realID) }
    }

    private func resumeConfirmations(of localID: TodoID, with realID: TodoID?) {
        for continuation in confirmations.removeValue(forKey: localID) ?? [] {
            continuation.resume(returning: realID)
        }
    }

    private func undoCreate(_ localID: TodoID) {
        guard let index = created.firstIndex(where: { $0.todo.id == localID }) else {
            guard let realID = settledCreates[localID] else { return }
            actions.say("Undone · removed")
            trash(realID)
            return
        }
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

    static let localPrefix = "local-"
}
