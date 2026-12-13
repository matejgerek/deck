import DeckCore
import Foundation

@MainActor
enum GetMeetingTool: AgentTool {
    struct Input: Decodable {
        var meeting: String
        var parts: [String]?
        var transcriptSearch: String?
        var speaker: String?
        var fromLine: Int?

        private enum CodingKeys: String, CodingKey {
            case meeting, parts, speaker
            case transcriptSearch = "transcript_search"
            case fromLine = "from_line"
        }

        var wantsTranscript: Bool { transcriptSearch != nil || speaker != nil || fromLine != nil }
    }

    static let definition = ToolDefinition(
        name: "get_meeting",
        title: "Read a meeting",
        description: "A recorded meeting's summary, suggested to-dos (with ids for review_suggestions), speakers, or "
            + "transcript lines. Default parts: summary and suggestions (summary and transcript when searching). "
            + "The transcript comes 80 lines at a time; "
            + "transcript_search returns matching lines with the lines around them, and speaker keeps only what one "
            + "person said (\"me\" is the user). Example: {\"meeting\": \"meeting:S2TD4M\", \"transcript_search\": \"API\", "
            + "\"speaker\": \"Peter\"}.",
        properties: [
            "meeting": ToolDefinition.text("A meeting id such as meeting:S2TD4M, or the meeting's title for its latest one"),
            "parts": ["type": "array", "items": ["enum": ["summary", "suggestions", "speakers", "transcript"]]],
            "transcript_search": ToolDefinition.text("Words to find in the transcript"),
            "speaker": ToolDefinition.text("Only lines by this speaker, e.g. Peter, or me"),
            "from_line": ["type": "integer", "description": "First transcript line to return, from 1"],
        ],
        required: ["meeting"],
        readOnly: true,
        idempotent: true
    )

    static func run(_ input: Input, in context: ToolContext) async -> ToolResult {
        let detail: MeetingDetail
        do throws(IDProblem) {
            detail = try await MeetingFinder(context: context).detail(input.meeting)
        } catch {
            return .failure(error.message)
        }
        let defaults = input.wantsTranscript ? ["summary", "transcript"] : ["summary", "suggestions"]
        let parts = Set(input.parts?.map { $0.lowercased() } ?? defaults)
        let title = detail.meeting.title
        context.begin(parts.contains("transcript") ? "Reading the \(title) transcript" : "Reading \(title)", .meeting(detail.meeting.id))
        let text = MeetingText(ids: context.ids, clock: context.clock, detail: detail)
        var blocks = [text.header()]
        if parts.contains("summary") { blocks.append(text.summary()) }
        if parts.contains("suggestions") { blocks.append(text.suggestions(display: context.stores.meetings.display)) }
        if parts.contains("speakers") { blocks.append(text.speakers()) }
        if parts.contains("transcript") {
            blocks.append(text.transcript(search: input.transcriptSearch, speaker: input.speaker, from: input.fromLine))
        }
        return .ok(blocks.joined(separator: "\n"))
    }
}
