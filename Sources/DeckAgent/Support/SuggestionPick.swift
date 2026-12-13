import DeckCore
import DeckState
import Foundation

@MainActor
struct SuggestionPick {
    var index: Int
    var adds: Bool
    var title: String?
    var place: (place: TodoPlace, name: String)?

    static func make(
        _ input: ReviewSuggestionsTool.Input,
        detail: MeetingDetail,
        in context: ToolContext
    ) async -> Result<[SuggestionPick], ProblemList> {
        var problems = ProblemList()
        let adds = input.add ?? []
        let index = adds.contains { $0.project != nil } ? await PlaceLoader(context: context).index(problems: &problems) : nil
        var picks: [SuggestionPick] = []
        var seen: Set<Int> = []
        let entries = adds.map { ($0.id, $0 as SuggestionPickInput?) } + (input.skip ?? []).map { ($0, nil) }
        for (text, add) in entries {
            do throws(IDProblem) {
                let position = try self.index(of: text, in: detail, context: context)
                guard seen.insert(position).inserted else { throw IDProblem("it's listed twice; add or skip it once") }
                var pick = SuggestionPick(index: position, adds: add != nil)
                if let title = add?.title?.trimmed, !title.isEmpty { pick.title = title }
                if let project = add?.project, let index {
                    pick.place = try index.destination(project: project, area: nil, heading: nil, currentProject: nil, ids: context.ids)
                }
                picks.append(pick)
            } catch {
                problems.add(text, error.message)
            }
        }
        return problems.isEmpty ? .success(picks) : .failure(problems)
    }

    private static func index(of text: String, in detail: MeetingDetail, context: ToolContext) throws(IDProblem) -> Int {
        let meeting = detail.meeting
        let position: Int
        if let number = Int(text.trimmed) {
            position = number - 1
        } else {
            let parsed = try context.resolve.parse(.suggestion, text)
            guard let index = parsed.index else {
                let code = context.ids.code(.meeting, meeting.id.rawValue)
                throw IDProblem("a suggested to-do id ends in its number, such as suggestion:\(code).1")
            }
            guard parsed.code == context.ids.code(.meeting, meeting.id.rawValue) else {
                throw IDProblem("it belongs to another meeting than \(meeting.title); review each meeting in its own call")
            }
            position = index
        }
        guard detail.suggestions.indices.contains(position) else {
            throw IDProblem("\(meeting.title) has \("suggested to-do".plural(detail.suggestions.count)); read them with get_meeting")
        }
        let suggestion = detail.suggestions[position]
        switch context.stores.meetings.display(suggestion) {
        case .pending: return position
        case .added: throw IDProblem("\(suggestion.title.quoted()) was already added")
        case .skipped: throw IDProblem("\(suggestion.title.quoted()) was already skipped")
        }
    }
}
