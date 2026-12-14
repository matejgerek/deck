import DeckCore
import Foundation

@MainActor
enum FindMeetingsTool: AgentTool {
    struct Input: Decodable {
        var search: String?
        var since: String?
    }

    static let definition = ToolDefinition(
        name: "find_meetings",
        title: "Find meetings",
        description: "Recorded meetings with ids. Without search: the last 10 meetings with how many suggested to-dos "
            + "wait. With search: meetings where those words were said or written, with the matching sentence and its "
            + "transcript line. Example: {\"search\": \"pricing proposal\", \"since\": \"2026-12-01\"}.",
        properties: [
            "search": ToolDefinition.text("Words said in the meeting, or a title or person"),
            "since": ToolDefinition.text("Only meetings on or after this day: yesterday, a weekday name, or YYYY-MM-DD"),
        ],
        required: [],
        readOnly: true,
        idempotent: true
    )

    private static let limit = 10

    static func run(_ input: Input, in context: ToolContext) async -> ToolResult {
        var since: Date?
        if let text = input.since {
            guard let day = context.clock.day(text), let start = context.clock.interval(of: day)?.start else {
                return .failure("Couldn't read since \(text.quoted()); use yesterday, a weekday name or YYYY-MM-DD.")
            }
            since = start > context.clock.now() ? context.clock.interval(of: day.adding(days: -7) ?? day)?.start : start
        }
        if let search = input.search?.trimmed, !search.isEmpty {
            return await find(search, since: since, in: context)
        }
        context.begin("Reading recent meetings")
        let pipeline = context.stores.pipeline
        do throws(AgentError) {
            let meetings = try await context.stores.read { try await pipeline.meetings() }
                .filter { since == nil || $0.start >= (since ?? .distantPast) }
                .sorted { $0.start > $1.start }
            guard !meetings.isEmpty else { return .ok("No recorded meetings\(since == nil ? "" : " in that time").") }
            let text = ItemText(ids: context.ids, clock: context.clock)
            let lines = meetings.prefix(limit).map { meeting in
                var line = "[\(context.ids.meeting(meeting.id))] \(meeting.title) · \(text.meetingWhen(meeting))"
                if meeting.pendingSuggestions > 0 { line += " · " + "suggested to-do".plural(meeting.pendingSuggestions) + " waiting" }
                return line + ScreenText.state(meeting.state)
            }
            return .ok(lines: lines, items: lines.count)
        } catch {
            return .failure("Couldn't read meetings. \(error.sentence)")
        }
    }

    private static func find(_ search: String, since: Date?, in context: ToolContext) async -> ToolResult {
        context.begin("Searching meetings for \(search.quoted())")
        let pipeline = context.stores.pipeline
        let hits: [MeetingSearchHit]
        do throws(AgentError) {
            hits = try await context.stores.read { try await pipeline.search(search) }
        } catch {
            return .failure("Couldn't search meetings. \(error.sentence)")
        }
        let found = hits.filter { since == nil || $0.meeting.start >= (since ?? .distantPast) }.prefix(limit)
        guard !found.isEmpty else { return .ok("No meetings mention \(search.quoted()). Try fewer or other words.") }
        var lines: [String] = []
        var details: [MeetingID: MeetingDetail] = [:]
        let itemText = ItemText(ids: context.ids, clock: context.clock)
        for hit in found {
            let detail: MeetingDetail?
            if let cached = details[hit.meeting.id] {
                detail = cached
            } else {
                detail = try? await context.stores.read { try await pipeline.meeting(hit.meeting.id) }
                if let detail { details[hit.meeting.id] = detail }
            }
            let number = detail?.transcript?.lines.firstIndex { $0.text == hit.sentence || $0.text.contains(hit.sentence) }
            let speaker = number.flatMap { detail?.transcript?.lines[$0].speaker.name }
            let quote = [number.map { "L\($0 + 1)" }, speaker.map { "\($0):" }].compactMap(\.self).joined(separator: " ")
            let when = itemText.meetingWhen(hit.meeting)
            let sentence = hit.sentence.isEmpty ? "" : " · \(quote.isEmpty ? "" : quote + " ")\(hit.sentence.clipped(160).quoted())"
            lines.append("[\(context.ids.meeting(hit.meeting.id))] \(hit.meeting.title) · \(when)\(sentence)")
        }
        return .ok(lines: lines, items: lines.count)
    }
}
