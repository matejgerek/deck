import DeckCore
import Foundation

@MainActor
enum GetActivityTool: AgentTool {
    struct Input: Decodable {
        var since: String?
        var about: String?
    }

    static let definition = ToolDefinition(
        name: "get_activity",
        title: "Read recent activity",
        description: "What the user did in Deck over a longer stretch than the screen text's last moves, newest first: "
            + "what they looked at, completed, moved, added or skipped, and changes the agent made. "
            + "Example: {\"since\": \"2h\", \"about\": \"todo:R7KQ2A\"}.",
        properties: [
            "since": ToolDefinition.text("How far back: 30m (default), 2h, today, yesterday, or a time such as 09:00"),
            "about": ToolDefinition.text("Only moves about this item: any id, such as todo:R7KQ2A or meeting:S2TD4M"),
        ],
        required: [],
        readOnly: true,
        idempotent: true
    )

    private static let limit = 40

    static func run(_ input: Input, in context: ToolContext) async -> ToolResult {
        guard let since = since(input.since, clock: context.clock) else {
            return .failure("Couldn't read since \(input.since?.quoted() ?? ""). Use 30m, 2h, today, yesterday or a time like 09:00.")
        }
        var target: ActivityTarget?
        if let about = input.about {
            do {
                target = try await self.target(about, in: context)
            } catch {
                return .failure(error.message)
            }
        }
        context.begin("Reading your recent moves", target)
        let events = await context.stores.moves.recent(since: since, about: target)
        let words = MoveText(ids: context.ids, activity: context.stores.activity)
        let lines = events.reversed().compactMap { event in
            words.phrase(event).map { "\(context.clock.seconds(event.time)) \($0)" }
        }
        let header = "Moves since \(context.clock.dateTime(since)), newest first"
        guard !lines.isEmpty else { return .ok("\(header): none.") }
        let more = lines.count > limit ? ["+\(lines.count - limit) older"] : []
        return .ok(lines: ["\(header):"] + lines.prefix(limit) + more)
    }

    static func since(_ text: String?, clock: AgentClock) -> Date? {
        let now = clock.now()
        guard let text = text?.trimmed.lowercased(), !text.isEmpty else { return now.addingTimeInterval(-30 * 60) }
        if text == "today" || text == "yesterday" { return clock.day(text).flatMap(clock.interval)?.start }
        let digits = text.prefix { $0.isNumber }
        if let count = Int(digits), count > 0 {
            let unit = String(text.dropFirst(digits.count)).trimmed
            let minutes: Double? = switch unit.first {
            case nil, "m": Double(count)
            case "h": Double(count) * 60
            case "d": Double(count) * 24 * 60
            default: nil
            }
            if let minutes, !unit.contains(":") {
                let start = now.addingTimeInterval(-minutes * 60)
                return start > .distantPast ? start : nil
            }
        }
        return clock.moment(text)
    }

    private static func target(_ text: String, in context: ToolContext) async throws(IDProblem) -> ActivityTarget {
        let kind = IDText(text)?.kind ?? .todo
        if kind == .suggestion {
            let parsed = try context.resolve.parse(.suggestion, text)
            let meeting = try await context.resolve.raw(.meeting, "meeting:\(parsed.code)")
            return .suggestion(parsed.index ?? 0, of: MeetingID(meeting))
        }
        let raw = try await context.resolve.raw(kind, text)
        let type = ActivityTargetType(rawValue: kind.rawValue) ?? .todo
        return ActivityTarget(type: type, id: raw)
    }
}
