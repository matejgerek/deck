import DeckCore
import DeckState
import Foundation

@MainActor
struct TodoUpdatePlan {
    var todo: Todo
    var inToday: Bool
    var edit: TodoEdit?
    var move: (place: TodoPlace, name: String)?
    var status: TodoStatus?
    var when: TodoSchedule?

    static func make(_ changes: [TodoChangeInput], in context: ToolContext) async -> Result<[TodoUpdatePlan], ProblemList> {
        var problems = ProblemList()
        var found: [(Int, TodoID)] = []
        for (position, change) in changes.enumerated() {
            do throws(IDProblem) {
                found.append((position, try await context.resolve.todo(change.id)))
            } catch {
                problems.add("changes[\(position)] \(change.id)", error.message)
            }
        }
        let todos = await TodoFetcher(context: context).todos(found.map(\.1))
        var index: PlaceIndex?
        if changes.contains(where: { $0.project != nil || $0.area != nil || $0.heading != nil }) {
            index = await PlaceLoader(context: context).index(problems: &problems)
        }
        var plans: [TodoUpdatePlan] = []
        for (position, id) in found {
            let change = changes[position]
            guard let todo = todos[id] else {
                problems.add("changes[\(position)] \(change.id)", "Things has no such to-do any more; read get_todos again.")
                continue
            }
            let name = "changes[\(position)] \(change.id) \(todo.title.quoted())"
            var builder = TodoUpdateBuilder(todo: todo, name: name, context: context, index: index)
            if let plan = builder.plan(change, inToday: context.stores.todayItem(id) != nil) { plans.append(plan) }
            problems.lines += builder.problems.lines
        }
        return problems.isEmpty ? .success(plans) : .failure(problems)
    }

    func apply(in context: ToolContext) async -> [IntentOutcome] {
        var outcomes: [IntentOutcome] = []
        if let edit { outcomes.append(await run(.edit(edit), in: context)) }
        if let move { outcomes.append(await run(.move(move.place), in: context)) }
        if let status {
            let mutation: TodoMutation = switch status {
            case .completed: .complete
            case .canceled: .cancel
            case .open: .reopen
            }
            outcomes.append(await run(mutation, in: context))
        }
        if let when { outcomes.append(await run(.schedule(when), in: context)) }
        return outcomes
    }

    private func run(_ mutation: TodoMutation, in context: ToolContext) async -> IntentOutcome {
        guard inToday else { return await context.stores.writes.apply(mutation, to: todo, placeTitle: move?.name) }
        let today = context.stores.today
        let id = todo.id
        return switch mutation {
        case .complete: today.complete(id)
        case .reopen: today.reopen(id)
        case .cancel: today.cancel(id)
        case let .schedule(when, _): today.schedule(id, to: when)
        case let .edit(edit): today.edit(id, edit)
        case let .move(place): today.move(id, to: place, title: move?.name)
        case .trash: .refused("Deck doesn't trash to-dos; the user can do that in Things")
        }
    }

    static func label(_ plans: [TodoUpdatePlan], clock: AgentClock) -> String {
        let subject = plans.count == 1 ? plans[0].todo.title : "to-do".plural(plans.count)
        let whens = Set(plans.compactMap(\.when))
        if whens.count == 1, let when = whens.first, plans.allSatisfy({ $0.when != nil && $0.onlyOneChange }) {
            return "Moving \(subject) to \(clock.schedule(when))"
        }
        if plans.allSatisfy({ $0.status == .completed && $0.onlyOneChange }) { return "Completing \(subject)" }
        let places = Set(plans.compactMap { $0.move?.name })
        if places.count == 1, let place = places.first, plans.allSatisfy({ $0.move != nil && $0.onlyOneChange }) {
            return "Moving \(subject) to \(place)"
        }
        if plans.allSatisfy({ $0.edit?.title != nil && $0.onlyOneChange }), plans.count == 1 { return "Renaming \(subject)" }
        return "Changing \(subject)"
    }

    private var onlyOneChange: Bool {
        [edit != nil, move != nil, status != nil, when != nil].filter(\.self).count == 1
    }
}
