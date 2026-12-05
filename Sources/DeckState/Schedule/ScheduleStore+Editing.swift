import DeckCore
import Foundation

extension ScheduleStore {
    public var canEditSelection: Bool {
        guard let entry = selectedEntry else { return false }
        return entry.event.isEditable && !entry.isDeclined && !entry.event.isAllDay
    }

    public func beginEdit() {
        guard editing == nil, let entry = selectedEntry, canEditSelection else { return }
        guard !localEvents.contains(where: { $0.event.id == entry.id }) else {
            actions.say("Still adding it to your calendar")
            return
        }
        let event = entry.event
        let minutes = Int(event.end.timeIntervalSince(event.start) / 60)
        editTitle = event.title
        editing = EventEditing(
            event: event,
            start: event.start,
            minutes: max(Self.editStep, minutes),
            calendarName: shownDay?.calendars[event.calendar]?.title,
            color: entry.color
        )
        focus.area = .schedule
        focus.push(.eventEditor)
    }

    public func shiftEdit(by minutes: Int) {
        editing?.start.addTimeInterval(TimeInterval(minutes * 60))
    }

    public func resizeEdit(by minutes: Int) {
        guard let current = editing?.minutes else { return }
        editing?.minutes = max(Self.editStep, current + minutes)
    }

    public func saveEdit() {
        guard let editing else { return }
        let title = editTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        endEdit()
        var edited = editing.event
        edited.title = title.isEmpty ? editing.event.title : title
        edited.start = editing.start
        edited.end = editing.end
        guard edited != editing.event else { return }
        let target = editing.calendarName.map { "\($0) calendar" } ?? "your calendar"
        update(editing.event, to: edited, doneText: "Saved to \(target)")
    }

    public func cancelEdit() {
        guard editing != nil else { return }
        endEdit()
    }

    public func blockStart(for title: String) -> Date? {
        shownDay?.events
            .filter { !$0.isAllDay && !$0.isDeclined && $0.title == title }
            .map(\.start)
            .min()
    }

    var selectedEntry: ScheduleEntry? {
        guard let id = selection else { return nil }
        return agenda?.entries.first { $0.id == id }
    }

    private func endEdit() {
        editing = nil
        editTitle = ""
        if focus.layer == .eventEditor {
            focus.backOut()
        }
    }

    public static let editStep = 15
}
