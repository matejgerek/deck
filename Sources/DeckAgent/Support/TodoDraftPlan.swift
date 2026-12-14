import DeckCore
import DeckState
import Foundation

@MainActor
struct TodoDraftPlan {
    var draft: TodoDraft
    var note: String

    static func make(_ items: [NewTodoInput], in context: ToolContext) async -> Result<[TodoDraftPlan], ProblemList> {
        var problems = ProblemList()
        var index: PlaceIndex?
        if items.contains(where: { $0.project != nil || $0.area != nil || $0.heading != nil }) {
            index = await PlaceLoader(context: context).index(problems: &problems)
        }
        var plans: [TodoDraftPlan] = []
        for (position, item) in items.enumerated() {
            let name = "todos[\(position)] \(item.title.quoted())"
            if let plan = await plan(item, index: index, name: name, problems: &problems, in: context) { plans.append(plan) }
        }
        return problems.isEmpty ? .success(plans) : .failure(problems)
    }

    private static func plan(
        _ item: NewTodoInput,
        index: PlaceIndex?,
        name: String,
        problems: inout ProblemList,
        in context: ToolContext
    ) async -> TodoDraftPlan? {
        let before = problems.lines.count
        let title = item.title.trimmed
        if title.isEmpty { problems.add(name, "a to-do needs a title") }
        let when = item.when.map { context.clock.when($0) } ?? .anytime
        if when == nil { problems.add(name, DayWords.whenProblem(item.when)) }
        let deadline = item.deadline.flatMap { context.clock.day($0) }
        if item.deadline != nil, deadline == nil { problems.add(name, DayWords.dayProblem(item.deadline)) }
        var destination: (place: TodoPlace, name: String)?
        do throws(IDProblem) {
            destination = try index?.destination(
                project: item.project, area: item.area, heading: item.heading, currentProject: nil, ids: context.ids
            )
        } catch {
            problems.add(name, error.message)
        }
        var notes = item.notes ?? ""
        var source = ""
        if let meeting = item.fromMeeting {
            do throws(IDProblem) {
                let detail = try await MeetingFinder(context: context).detail(meeting)
                notes = MeetingReference(meeting: detail.meeting).joined(to: notes)
                source = detail.meeting.title
            } catch {
                problems.add(name, error.message)
            }
        }
        guard problems.lines.count == before, let when else { return nil }
        let draft = TodoDraft(
            title: title, notes: notes, when: when, tags: item.tags ?? [], deadline: deadline,
            place: destination?.place, checklist: item.checklist ?? []
        )
        let notesText = [destination.map { "in \($0.name)" }, source.isEmpty ? nil : "from \(source)"].compactMap(\.self)
        return TodoDraftPlan(draft: draft, note: notesText.isEmpty ? "" : " (\(notesText.joined(separator: ", ")))")
    }
}
