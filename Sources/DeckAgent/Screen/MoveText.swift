import DeckCore
import DeckState
import Foundation

@MainActor
struct MoveText {
    let ids: AgentIDs
    let activity: ActivityTracker

    static let skipped: Set<String> = [
        "layer.entered", "layer.left", "command.run", "command.refused", "todo.write_settled", "timeblock.opened",
        "palette.opened", "palette.closed", "recording.warning_changed", "recording.countdown_ended",
    ]
    private static let skippedObjects: Set<String> = ["app", "health", "permission", "setting", "pipeline", "agent"]

    func phrase(_ event: ActivityEvent) -> String? {
        guard event.actor != .system, !Self.skipped.contains(event.name),
              let object = event.name.split(separator: ".").first, !Self.skippedObjects.contains(String(object)),
              event.outcome != .failed, event.outcome != .timeout else { return nil }
        guard let verb = verb(event) else { return nil }
        let agent = event.properties["client"].flatMap(text) ?? "the agent"
        let by = event.actor == .agent ? " (by \(agent))" : ""
        return verb + by
    }

    private func verb(_ event: ActivityEvent) -> String? {
        let thing = thing(event.target)
        switch event.name {
        case "overlay.shown": return "opened Deck"
        case "overlay.hidden": return "closed Deck"
        case "focus.changed": return focus(event, thing: thing)
        case "todo.completed": return event.outcome == .cancelled ? "took back completing \(thing)" : "completed \(thing)"
        case "todo.reopened": return "reopened \(thing)"
        case "todo.canceled": return "canceled \(thing)"
        case "todo.deferred": return "moved \(thing) to \(option(event))"
        case "todo.moved": return "moved \(thing)" + (event.properties["to"].flatMap(text).map { " to \($0)" } ?? "")
        case "todo.created": return "added \(thing)"
        case "todo.edited": return "edited \(thing)" + (event.properties["field"].flatMap(text).map { " (\($0))" } ?? "")
        case "todo.detail_viewed": return "read the details of \(thing)\(seconds(event))"
        case "todo.opened_in_things": return "opened \(thing) in its app"
        case "suggestion.decided": return "\(event.properties["decision"].flatMap(text) ?? "decided") suggested to-do \(thing)"
        case "meeting.opened": return "opened meeting \(thing)"
        case "meeting.tab_shown": return "looked at the \(event.properties["tab"].flatMap(text) ?? "other") tab of \(thing)"
        case "meeting.searched": return "searched meetings"
        case "event.joined": return "joined \(thing)"
        case "event.edited": return "edited event \(thing)"
        case "timeblock.created": return "blocked time for \(thing)"
        case "recording.started": return "started recording"
        case "recording.stopped": return "stopped recording"
        case "action.undone": return "undid the last change"
        case "palette.ran": return "ran a command from ⌘K"
        default: return nil
        }
    }

    private func focus(_ event: ActivityEvent, thing: String) -> String {
        let area = event.properties["area"].flatMap(text).map(Self.areaName) ?? "Deck"
        let from = event.properties["from_area"].flatMap(text).map(Self.areaName)
        let moved = from.map { $0 == area ? "" : "\($0) → \(area), " } ?? ""
        let steps = event.properties["steps"].flatMap(number) ?? 1
        let passed = steps > 1 ? "passed \(steps - 1), " : ""
        guard event.target != nil else { return moved.isEmpty ? "went to \(area)" : String(moved.dropLast(2)) }
        return "\(moved)\(passed)stopped on \(thing)"
    }

    func thing(_ target: ActivityTarget?) -> String {
        guard let target else { return "something" }
        let title = activity.title(for: target).map { $0.clipped(60).quoted() }
        let id = ids.target(target).map { "[\($0)]" }
        let parts = [title, id].compactMap(\.self)
        return parts.isEmpty ? "a \(target.type.rawValue)" : parts.joined(separator: " ")
    }

    private func option(_ event: ActivityEvent) -> String {
        switch event.properties["option"].flatMap(text) {
        case "date"?: "a date"
        case let option?: option
        case nil: "another day"
        }
    }

    private func seconds(_ event: ActivityEvent) -> String {
        guard let ms = event.properties["dwell_ms"].flatMap(number) ?? event.milliseconds else { return "" }
        return " for \(max(1, ms / 1000)) s"
    }

    private func text(_ value: ActivityValue) -> String? {
        if case let .string(text) = value { return text }
        return nil
    }

    private func number(_ value: ActivityValue) -> Int? {
        if case let .int(number) = value { return number }
        return nil
    }

    static func areaName(_ name: String) -> String {
        switch name {
        case "today": "Today"
        case "schedule": "Schedule"
        case "meetings": "From meetings"
        default: name
        }
    }
}
