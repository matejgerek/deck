import DeckCore
import DeckState
import Foundation

@MainActor
enum UpdateTodosTool: AgentTool {
    struct Input: Decodable {
        var changes: [TodoChangeInput]
    }

    static let definition = ToolDefinition(
        name: "update_todos",
        title: "Update to-dos",
        description: "Change one or more to-dos in one call, in Open work or any other Things list: mark done, reopen, "
            + "cancel, move to another day, rename, edit notes, tags, deadline or checklist, or move to another "
            + "project, area or heading. Now is Things Today for work to-dos and holds at most 3: when \"now\" "
            + "puts a to-do in Now and \"anytime\" takes it out. If Now is full, ask which one to take out. "
            + "Use ids from the screen text or get_todos. Put every to-do the user mentioned "
            + "into this one call. Example: {\"changes\": [{\"id\": \"todo:R7KQ2A\", \"status\": \"done\"}, "
            + "{\"id\": \"todo:H1PX7M\", \"when\": \"tomorrow\"}, {\"id\": \"todo:C4LM9B\", \"when\": \"2026-12-15\", "
            + "\"project\": \"project:L4SS2Q\"}]}.",
        properties: [
            "changes": ToolDefinition.list(of: [
                "id": ToolDefinition.text("A to-do id such as todo:R7KQ2A"),
                "status": ["enum": ["done", "open", "canceled"]],
                "when": ToolDefinition.text(
                    "now (same as today), anytime (out of Now), evening, tomorrow, someday, a weekday name, or YYYY-MM-DD"
                ),
                "title": ToolDefinition.text("New title"),
                "notes": ToolDefinition.text("Replaces the notes"),
                "append_notes": ToolDefinition.text("Added under the existing notes"),
                "tags": ToolDefinition.texts("Replaces the tags"),
                "deadline": ["type": ["string", "null"], "description": "YYYY-MM-DD, or null to clear"],
                "add_checklist": ToolDefinition.texts("Checklist items to add"),
                "project": ToolDefinition.text("Move to this project, e.g. project:L4SS2Q or its title; none takes it out"),
                "area": ToolDefinition.text("Move to this area, e.g. area:W0RK3X or its title; none takes it out"),
                "heading": ToolDefinition.text("A heading inside the project, by id or title"),
            ], required: ["id"], description: "One entry per to-do"),
        ],
        required: ["changes"],
        readOnly: false,
        idempotent: true
    )

    static func changeCount(of input: Input) -> Int {
        input.changes.count
    }

    static func run(_ input: Input, in context: ToolContext) async -> ToolResult {
        let plans: [TodoUpdatePlan]
        switch await TodoUpdatePlan.make(input.changes, in: context) {
        case let .success(made): plans = made
        case let .failure(problems): return .invalid(problems.lines, tool: definition.name)
        }
        let label = TodoUpdatePlan.label(plans, clock: context.clock)
        var report = ChangeReport()
        for (position, plan) in plans.enumerated() {
            guard context.isLive else {
                report.stop(remaining: plans.count - position)
                break
            }
            context.stores.activity.remember(plan.todo.title, for: .todo(plan.todo.id))
            context.begin(label, .todo(plan.todo.id))
            for outcome in await plan.apply(in: context) { report.add(outcome) }
        }
        return .changes(report)
    }
}
