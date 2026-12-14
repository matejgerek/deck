import DeckCore
import Foundation

struct ThingsExpectation: Sendable {
    var mutation: TodoMutation
    var today: Day
    var tomorrow: Day
    var notesBefore = ""

    func isMet(by state: ThingsTodoState) -> Bool {
        switch mutation {
        case .complete: state.status == .completed
        case .reopen: state.status == .open
        case .cancel: state.status == .canceled
        case .trash: state.trashed
        case let .move(place): isPlaced(state, place)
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
        case .anytime: state.start == 1 && state.startDate == nil
        case .someday: state.start == 2 && state.startDate == nil
        }
    }

    private func hasReminder(_ state: ThingsTodoState, _ reminder: TimeOfDay?, _ when: TodoSchedule) -> Bool {
        guard let reminder, when != .someday, when != .anytime else { return true }
        return state.reminderTime.flatMap(ThingsReminderTime.decode) == reminder
    }

    private func isInToday(_ state: ThingsTodoState) -> Bool {
        guard let start = state.startDate else { return false }
        return start <= ThingsPackedDate.encode(today) && (state.start == 1 || state.start == 2)
    }

    private func isPlaced(_ state: ThingsTodoState, _ place: TodoPlace) -> Bool {
        switch place {
        case .noProjectOrArea: state.project == nil && state.heading == nil && state.area == nil
        case let .area(area): state.area == area.rawValue && state.project == nil && state.heading == nil
        case let .project(_, heading?): state.heading == heading.rawValue
        case let .project(project, nil): state.project == project.rawValue && state.heading == nil
        }
    }

    private func isEdited(_ state: ThingsTodoState, _ edit: TodoEdit) -> Bool {
        if let title = edit.title, state.title != title { return false }
        let notes = state.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if let more = edit.appendNotes {
            let base = (edit.notes ?? notesBefore).trimmingCharacters(in: .whitespacesAndNewlines)
            let tail = more.trimmingCharacters(in: .whitespacesAndNewlines)
            let minimum = base.isEmpty ? tail.count : base.count + tail.count + 1
            guard notes.hasPrefix(base), notes.hasSuffix(tail), notes.count >= minimum else { return false }
        } else if let expected = edit.notes, notes != expected.trimmingCharacters(in: .whitespacesAndNewlines) {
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
