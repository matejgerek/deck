import DeckCore
import Foundation

extension ScheduleStore {
    func create(
        _ draft: EventDraft,
        doneText: String,
        failureText: String,
        event: String? = nil,
        settled: (@MainActor (Result<EventID, any Error>) -> Void)? = nil
    ) {
        let local = CalendarEvent(
            id: EventID("local-\(UUID().uuidString)"), title: draft.title, start: draft.start, end: draft.end, calendar: draft.calendar
        )
        localEvents.append(LocalEvent(event: local))
        actions.done(doneText, event: event) { [weak self] in self?.undoCreate(local.id) }
        let provider = provider
        Task { [weak self] in
            guard let self else { return }
            do {
                let realID = try await Deadline.run(within: self.timeout) { try await provider.create(draft) }
                settled?(.success(realID))
                self.confirmCreate(local.id, as: realID)
                await self.refresh()
            } catch {
                StateLog.state.error("Adding an event failed: \(String(describing: error), privacy: .public)")
                settled?(.failure(error))
                self.localEvents.removeAll { $0.event.id == local.id }
                self.actions.failed(failureText, event: event) { [weak self] in
                    self?.create(draft, doneText: doneText, failureText: failureText, event: event, settled: settled)
                }
            }
        }
    }

    func update(_ original: CalendarEvent, to edited: CalendarEvent, doneText: String, isUndo: Bool = false) {
        if isUndo {
            actions.say("Undone · synced back to your calendar")
        } else {
            actions.done(doneText, event: "event.edited") { [weak self] in
                self?.update(edited, to: original, doneText: doneText, isUndo: true)
            }
        }
        let started = activity.now()
        let edit = EventEdit(
            event: original.id,
            title: edited.title == original.title ? nil : edited.title,
            start: edited.start == original.start ? nil : edited.start,
            end: edited.end == original.end ? nil : edited.end
        )
        let write = eventOverrides[original.id, default: OptimisticOverride(original: original)].add(edit)
        let provider = provider
        let work = writeQueue.add(for: original.id, within: timeout) { try await provider.update(edit, span: .thisEvent) }
        Task { [weak self] in
            let result = await work.result
            guard let self else { return }
            do {
                try result.get()
                if !isUndo { self.logEdit(original, to: edited, started: started, error: nil) }
                self.eventOverrides[original.id]?.markSent(write, at: self.clock())
                await self.refresh()
            } catch {
                StateLog.state.error("Saving an event failed: \(String(describing: error), privacy: .public)")
                if !isUndo { self.logEdit(original, to: edited, started: started, error: error) }
                self.eventOverrides[original.id] = self.eventOverrides[original.id]?.without(write)
                self.actions.failed("Couldn't save it to your calendar", event: "event.edited") { [weak self] in
                    self?.update(original, to: edited, doneText: doneText, isUndo: isUndo)
                }
            }
        }
    }

    func isAwaitingCreation(_ id: EventID) -> Bool {
        localEvents.contains { $0.event.id == id && $0.realID == nil }
    }

    func shown(_ day: ScheduleDay) -> ScheduleDay {
        let baseIDs = Set(day.events.map(\.id))
        let targetDay = Day(day.now, calendar: calendar)
        let local = localEvents
            .filter { local in
                !local.isUndone
                    && Day(local.event.start, calendar: calendar) == targetDay
                    && !(local.realID.map(baseIDs.contains) ?? false)
            }
            .map { $0.event.with(id: $0.realID ?? $0.event.id) }
        var copy = day
        copy.events = (day.events.filter { !hiddenEvents.contains($0.id) } + local).map { eventOverrides[$0.id]?.item ?? $0 }
        return copy
    }

    func reconcile(with events: [CalendarEvent]) {
        let moment = clock()
        let window = TimeInterval(timing.confirm.components.seconds)
        let base = Dictionary(events.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        eventOverrides = eventOverrides.filter { id, override in
            override.isNeeded(over: base[id], at: moment, window: window)
        }
        localEvents.removeAll { local in
            guard let realID = local.realID, let createdAt = local.createdAt else { return false }
            return base[realID] != nil || moment.timeIntervalSince(createdAt) >= window
        }
        hiddenEvents = hiddenEvents.filter { base[$0] != nil || writeQueue.isBusy($0) }
    }

    private func confirmCreate(_ localID: EventID, as realID: EventID) {
        settledCreates[localID] = realID
        guard let index = localEvents.firstIndex(where: { $0.event.id == localID }) else { return }
        localEvents[index].realID = realID
        localEvents[index].createdAt = clock()
        if selectedRow == .event(localID) { selectedRow = .event(realID) }
        if localEvents[index].isUndone {
            remove(realID)
        }
    }

    private func undoCreate(_ localID: EventID) {
        if let index = localEvents.firstIndex(where: { $0.event.id == localID }) {
            localEvents[index].isUndone = true
            actions.say("Undone · removed from your calendar")
            if let realID = localEvents[index].realID { remove(realID) }
            return
        }
        guard let realID = settledCreates.removeValue(forKey: localID) else { return }
        actions.say("Undone · removed from your calendar")
        remove(realID)
    }

    private func remove(_ id: EventID) {
        hiddenEvents.insert(id)
        let provider = provider
        let work = writeQueue.add(for: id, within: timeout) { try await provider.delete(id, span: .thisEvent) }
        Task { [weak self] in
            let result = await work.result
            guard let self else { return }
            do {
                try result.get()
                await self.refresh()
            } catch {
                StateLog.state.error("Removing an event failed: \(String(describing: error), privacy: .public)")
                self.hiddenEvents.remove(id)
                self.actions.failed("Couldn't remove it from your calendar") { [weak self] in self?.remove(id) }
            }
        }
    }
}
