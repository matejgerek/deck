import DeckCore
import Foundation

extension ScheduleStore {
    var focusedItem: FocusedItem? {
        switch selectedRowID {
        case let .event(id)?:
            return FocusedItem(.event(id), title: selectedEntry?.event.title)
        case let .gap(end)?:
            return FocusedItem(ActivityTarget(type: .gap, id: end.formatted(.iso8601)))
        case nil:
            return nil
        }
    }

    func logEdit(_ original: CalendarEvent, to edited: CalendarEvent, started: Date, error: (any Error)?) {
        let changed = [
            original.start == edited.start ? nil : "start",
            original.end == edited.end ? nil : "end",
            original.title == edited.title ? nil : "title",
        ].compactMap(\.self)
        let before = Int(original.end.timeIntervalSince(original.start) / 60)
        let after = Int(edited.end.timeIntervalSince(edited.start) / 60)
        var properties: [String: ActivityValue] = [
            "changed": .string(changed.joined(separator: ",")),
            "shift_min": .int(Int(edited.start.timeIntervalSince(original.start) / 60)),
            "duration_delta_min": .int(after - before),
            "is_recurring": .bool(original.isRecurring),
        ]
        if let error { properties["error"] = .string(ActivityError.code(error)) }
        activity.log(
            "event.edited",
            target: .event(original.id),
            outcome: error.map(ActivityError.outcome) ?? .ok,
            ms: activity.milliseconds(since: started),
            label: edited.title,
            p: properties
        )
    }
}
