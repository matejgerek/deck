import DeckCore
import DeckState
import Foundation

@MainActor
enum BlockTimeTool: AgentTool {
    struct Input: Decodable {
        var todo: String
        var start: String
        var minutes: Int?
    }

    static let definition = ToolDefinition(
        name: "block_time",
        title: "Block time for a to-do",
        description: "Put a to-do on the user's own calendar as a time block, the same as B in Deck. It never invites "
            + "anyone. Pick a free slot from the screen text or get_schedule. Example: {\"todo\": \"todo:R7KQ2A\", "
            + "\"start\": \"15:00\", \"minutes\": 60} or {\"todo\": \"todo:R7KQ2A\", \"start\": \"tomorrow 09:30\"}.",
        properties: [
            "todo": ToolDefinition.text("A to-do id such as todo:R7KQ2A"),
            "start": ToolDefinition.text("HH:MM for today, or tomorrow HH:MM, a weekday name and HH:MM, or YYYY-MM-DD HH:MM"),
            "minutes": ["type": "integer", "description": "Length in minutes, default 30"],
        ],
        required: ["todo", "start"],
        readOnly: false,
        idempotent: false
    )

    private static let longest = 8 * 60

    static func run(_ input: Input, in context: ToolContext) async -> ToolResult {
        let id: TodoID
        do throws(IDProblem) {
            id = try await context.resolve.todo(input.todo)
        } catch {
            return .invalid([error.message], tool: definition.name)
        }
        guard let todo = await TodoFetcher(context: context).todos([id])[id] else {
            return .invalid(["Things has no to-do for \(input.todo) any more."], tool: definition.name)
        }
        guard let start = context.clock.moment(input.start) else {
            let problem = "start \(input.start.quoted()) isn't a time; use 15:00, tomorrow 09:30 or 2026-12-15 15:00"
            return .invalid([problem], tool: definition.name)
        }
        guard start.timeIntervalSince(context.clock.now()) > -5 * 60 else {
            return .invalid(["\(context.clock.dateTime(start)) has already passed; pick a time from now on"], tool: definition.name)
        }
        let minutes = input.minutes ?? 30
        guard (5...longest).contains(minutes) else {
            return .invalid(["minutes must be between 5 and \(longest)"], tool: definition.name)
        }
        guard context.isLive else { return .changes(ChangeReport(lines: [], done: 0, attempted: 0, stopped: true)) }
        context.begin("Blocking \(minutes) min for \(todo.title)", .todo(id))
        var report = ChangeReport()
        let outcome = context.stores.board.blocks.block(id, at: start, minutes: minutes, title: todo.title)
        let day = context.clock.day(of: start)
        report.add(outcome, suffix: day == context.clock.today ? "" : " (\(context.clock.relative(day)))")
        return .changes(report)
    }
}
