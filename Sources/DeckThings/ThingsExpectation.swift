import DeckCore
import Foundation

struct ThingsExpectation: Sendable {
    var mutation: TodoMutation
    var today: Day
    var tomorrow: Day

    func isMet(by state: ThingsTodoState) -> Bool {
        switch mutation {
        case .complete: state.status == .completed
        case .reopen: state.status == .open
        case .cancel: state.status == .canceled
        case .trash: state.trashed
        case .move: false
        case let .schedule(when, reminder): isScheduled(state, when) && hasReminder(state, reminder, when)
        case let .edit(edit): isEdited(state, edit)
        }
    }

    private func isScheduled(_ state: ThingsTodoState, _ when: TodoSchedule) -> Bool {
        switch when {
        case .today: isInToday(state) && !state.isEvening
        case .evening: isInToday(state) && state.isEvening
        case .tomorrow: state.startDate == ThingsPackedDate.encode(tomorrow)
        case let .date(day) where day <= today: isInToday(state) && !state.isEvening
        case let .date(day): state.startDate == ThingsPackedDate.encode(day)
        case .someday: state.start == 2 && state.startDate == nil
        }
    }

    private func hasReminder(_ state: ThingsTodoState, _ reminder: TimeOfDay?, _ when: TodoSchedule) -> Bool {
        guard let reminder, when != .someday else { return true }
        return state.reminderTime.flatMap(ThingsReminderTime.decode) == reminder
    }

    private func isInToday(_ state: ThingsTodoState) -> Bool {
        guard let start = state.startDate else { return false }
        return start <= ThingsPackedDate.encode(today) && (state.start == 1 || state.start == 2)
    }

    private func isEdited(_ state: ThingsTodoState, _ edit: TodoEdit) -> Bool {
        if let title = edit.title, state.title != title { return false }
        if let notes = edit.notes, state.notes.trimmingCharacters(in: .whitespacesAndNewlines)
            != notes.trimmingCharacters(in: .whitespacesAndNewlines) {
            return false
        }
        if let tags = edit.tags, Set(state.tags.map { $0.lowercased() }) != Set(tags.map { $0.lowercased() }) {
            return false
        }
        if let items = edit.appendChecklist, Array(state.checklist.suffix(items.count)) != items { return false }
        switch edit.deadline {
        case nil: return true
        case .clear: return state.deadline == nil
        case let .set(day): return state.deadline == ThingsPackedDate.encode(day)
        }
    }
}
