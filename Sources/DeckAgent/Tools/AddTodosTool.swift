import DeckCore
import DeckState
import Foundation

@MainActor
enum AddTodosTool: AgentTool {
    struct Input: Decodable {
        var todos: [NewTodoInput]
    }

    static let definition = ToolDefinition(
        name: "add_todos",
        title: "Add to-dos",
        description: "Create one or more to-dos in Things in one call, in any list, project, area or heading. when "
            + "defaults to anytime, so it shows in Open work under its project with a New tag; use now only when the "
            + "user asks to do it now (Now holds 3). from_meeting links the to-do back to a meeting, like adding a suggested to-do. The "
            + "answer gives each new to-do's id, usable at once. Example: {\"todos\": [{\"title\": \"Ask for the higher "
            + "API tier\", \"when\": \"tomorrow\", \"project\": \"project:L4SS2Q\", \"from_meeting\": \"meeting:S2TD4M\"}]}.",
        properties: [
            "todos": ToolDefinition.list(of: [
                "title": ToolDefinition.text("Short, starts with a verb"),
                "notes": ToolDefinition.text("Notes"),
                "when": ToolDefinition.text("anytime (default), now, evening, tomorrow, someday, a weekday name, or YYYY-MM-DD"),
                "deadline": ToolDefinition.text("YYYY-MM-DD or a weekday name"),
                "tags": ToolDefinition.texts("Existing Things tag names"),
                "checklist": ToolDefinition.texts("Checklist items"),
                "project": ToolDefinition.text("A project id such as project:L4SS2Q, or its exact title"),
                "area": ToolDefinition.text("An area id such as area:W0RK3X, or its exact title (when there is no project)"),
                "heading": ToolDefinition.text("A heading of that project: heading id or exact title"),
                "from_meeting": ToolDefinition.text("A meeting id such as meeting:S2TD4M this to-do came from"),
            ], required: ["title"], description: "The to-dos to add"),
        ],
        required: ["todos"],
        readOnly: false,
        idempotent: false
    )

    private static let confirmLimit: Duration = .seconds(10)

    static func changeCount(of input: Input) -> Int {
        input.todos.count
    }

    static func run(_ input: Input, in context: ToolContext) async -> ToolResult {
        let plans: [TodoDraftPlan]
        switch await TodoDraftPlan.make(input.todos, in: context) {
        case let .success(made): plans = made
        case let .failure(problems): return .invalid(problems.lines, tool: definition.name)
        }
        var report = ChangeReport()
        var previous: TodoID?
        for (position, plan) in plans.enumerated() {
            guard context.isLive else {
                report.stop(remaining: plans.count - position)
                break
            }
            context.begin("Adding to-do \(plan.draft.title)")
            if let previous { await confirm(previous, in: context) }
            let (local, outcome) = context.stores.today.create(plan.draft)
            var suffix = plan.note
            if let local {
                context.stores.activity.remember(plan.draft.title, for: .todo(local))
                context.begin("Adding to-do \(plan.draft.title)", .todo(local))
                previous = local
                suffix = " [\(context.ids.todo(local))]" + suffix
                bindWhenConfirmed(local, in: context)
            }
            report.add(outcome, suffix: suffix)
        }
        return .changes(report)
    }

    private static func confirm(_ local: TodoID, in context: ToolContext) async {
        let today = context.stores.today
        _ = try? await Deadline.run(within: confirmLimit, orThrow: { AgentError.timedOut }, { await today.confirmedID(of: local) })
    }

    private static func bindWhenConfirmed(_ local: TodoID, in context: ToolContext) {
        let code = context.ids.code(.todo, local.rawValue)
        let today = context.stores.today
        let ids = context.ids
        Task { @MainActor in
            guard let real = await today.confirmedID(of: local) else { return }
            ids.bind(.todo, raw: real.rawValue, to: code)
        }
    }
}
