import DeckCore
import DeckState
import Foundation

@MainActor
struct TodoUpdateBuilder {
    let todo: Todo
    let name: String
    let context: ToolContext
    let index: PlaceIndex?
    var problems = ProblemList()

    init(todo: Todo, name: String, context: ToolContext, index: PlaceIndex?) {
        self.todo = todo
        self.name = name
        self.context = context
        self.index = index
    }

    mutating func plan(_ change: TodoChangeInput, inToday: Bool) -> TodoUpdatePlan? {
        var plan = TodoUpdatePlan(todo: todo, inToday: inToday)
        plan.status = change.status.flatMap { text in
            let status = Self.status(text)
            if status == nil { fail("status \(text.quoted()) isn't done, open or canceled") }
            return status
        }
        plan.when = change.when.flatMap { text in
            let when = context.clock.when(text)
            if when == nil { fail(DayWords.whenProblem(text)) }
            return when
        }
        plan.edit = edit(change)
        do throws(IDProblem) {
            plan.move = try index?.destination(
                project: change.project, area: change.area, heading: change.heading, currentProject: todo.projectID, ids: context.ids
            )
        } catch {
            fail(error.message)
        }
        if plan.when != nil, plan.status == .completed || plan.status == .canceled {
            fail("a to-do can't be closed and moved to a day at once; pick one")
        }
        if problems.isEmpty, plan.edit == nil, plan.move == nil, plan.status == nil, plan.when == nil {
            fail("nothing to change; give status, when, title, notes, tags, deadline, checklist, project or area")
        }
        return problems.isEmpty ? plan : nil
    }

    private mutating func edit(_ change: TodoChangeInput) -> TodoEdit? {
        var edit = TodoEdit(notes: change.notes, appendNotes: change.appendNotes, tags: change.tags, appendChecklist: change.addChecklist)
        if let title = change.title {
            if title.trimmed.isEmpty { fail("a to-do needs a title") }
            edit.title = title.trimmed
        }
        if let deadline = change.deadline {
            edit.deadline = deadline.change(with: context.clock)
            if edit.deadline == nil, case let .text(text) = deadline { fail(DayWords.dayProblem(text)) }
        }
        if edit.appendChecklist?.isEmpty == true { edit.appendChecklist = nil }
        let isEmpty = edit.title == nil && edit.notes == nil && edit.appendNotes == nil && edit.tags == nil
            && edit.deadline == nil && edit.appendChecklist == nil
        return isEmpty ? nil : edit
    }

    private mutating func fail(_ problem: String) {
        problems.add(name, problem)
    }

    static func status(_ text: String) -> TodoStatus? {
        switch text.trimmed.lowercased() {
        case "done", "complete", "completed": .completed
        case "open", "reopen", "reopened", "not done": .open
        case "canceled", "cancelled", "cancel": .canceled
        default: nil
        }
    }
}
