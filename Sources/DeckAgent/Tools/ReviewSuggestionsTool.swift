import DeckCore
import DeckState
import Foundation

@MainActor
enum ReviewSuggestionsTool: AgentTool {
    struct Input: Decodable {
        var meeting: String
        var add: [SuggestionPickInput]?
        var skip: [String]?
    }

    static let definition = ToolDefinition(
        name: "review_suggestions",
        title: "Add or skip suggested to-dos",
        description: "Add or skip a meeting's suggested to-dos in one call, the same as A and X in Deck. Added ones "
            + "become to-dos in Open work (under their project, marked New) linked to the meeting; a new title or a "
            + "project can be given per item. Ids come "
            + "from the screen text or get_meeting. Example: {\"meeting\": \"meeting:S2TD4M\", \"add\": [{\"id\": "
            + "\"suggestion:S2TD4M.1\"}, {\"id\": \"suggestion:S2TD4M.2\", \"title\": \"Email Peter the API docs\"}], "
            + "\"skip\": [\"suggestion:S2TD4M.3\"]}.",
        properties: [
            "meeting": ToolDefinition.text("The meeting id, such as meeting:S2TD4M"),
            "add": [
                "type": "array", "description": "Suggested to-dos to add",
                "items": [
                    "type": "object", "required": ["id"],
                    "properties": [
                        "id": ToolDefinition.text("A suggested to-do id such as suggestion:S2TD4M.2"),
                        "title": ToolDefinition.text("A better title, if wanted"),
                        "project": ToolDefinition.text("Put it in this project: id or exact title"),
                    ],
                ],
            ],
            "skip": ToolDefinition.texts("Suggested to-do ids to skip"),
        ],
        required: ["meeting"],
        readOnly: false,
        idempotent: true
    )

    static func changeCount(of input: Input) -> Int {
        (input.add?.count ?? 0) + (input.skip?.count ?? 0)
    }

    static func run(_ input: Input, in context: ToolContext) async -> ToolResult {
        let detail: MeetingDetail
        do throws(IDProblem) {
            detail = try await MeetingFinder(context: context).detail(input.meeting)
        } catch {
            return .failure(error.message)
        }
        let picks: [SuggestionPick]
        switch await SuggestionPick.make(input, detail: detail, in: context) {
        case let .success(made): picks = made
        case let .failure(problems): return .invalid(problems.lines, tool: definition.name)
        }
        guard !picks.isEmpty else { return .failure("Nothing to do: give add or skip with suggested to-do ids.") }
        let label = label(picks, meeting: detail.meeting.title)
        var report = ChangeReport()
        let meetings = context.stores.meetings
        for (position, pick) in picks.enumerated() {
            guard context.isLive else {
                report.stop(remaining: picks.count - position)
                break
            }
            context.begin(label, .suggestion(pick.index, of: detail.meeting.id))
            let suggestion = detail.suggestions[pick.index]
            if pick.adds {
                let outcome = meetings.add(suggestion, from: detail.meeting, surface: nil, title: pick.title, place: pick.place?.place)
                report.add(outcome, suffix: pick.place.map { " (in \($0.name))" } ?? "")
            } else {
                report.add(meetings.skip(suggestion, from: detail.meeting, surface: nil))
            }
        }
        return .changes(report)
    }

    private static func label(_ picks: [SuggestionPick], meeting: String) -> String {
        let added = picks.filter(\.adds).count
        let noun = "suggested to-do".plural(picks.count)
        if added == picks.count { return "Adding \(noun) from \(meeting)" }
        if added == 0 { return "Skipping \(noun) from \(meeting)" }
        return "Reviewing \(noun) from \(meeting)"
    }
}
