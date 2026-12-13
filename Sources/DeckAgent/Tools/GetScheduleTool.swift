import DeckCore
import Foundation

@MainActor
enum GetScheduleTool: AgentTool {
    struct Input: Decodable {
        var day: String?
    }

    static let definition = ToolDefinition(
        name: "get_schedule",
        title: "Read the schedule",
        description: "Events for one day with time, calendar, people, call link and whether the meeting was recorded, "
            + "plus free gaps of 30 minutes or more between 08:00 and 20:00. Today's remaining schedule is already in "
            + "the screen text. Example: {\"day\": \"tomorrow\"} or {\"day\": \"2026-12-15\"}.",
        properties: ["day": ToolDefinition.text("today (default), tomorrow, a weekday name, or YYYY-MM-DD")],
        required: [],
        readOnly: true,
        idempotent: true
    )

    private static let dayStart = 8
    private static let dayEnd = 20
    private static let minimumGap: TimeInterval = 30 * 60

    static func run(_ input: Input, in context: ToolContext) async -> ToolResult {
        let clock = context.clock
        guard let day = clock.day(input.day ?? "today"), let interval = clock.interval(of: day) else {
            return .failure("Couldn't read the day \(input.day?.quoted() ?? ""); use today, tomorrow, a weekday name or YYYY-MM-DD.")
        }
        let name = clock.relative(day)
        context.begin(day == clock.today ? "Reading today's schedule" : "Reading the schedule for \(name)")
        let calendar = context.stores.sources.calendar
        let pipeline = context.stores.pipeline
        let events: [CalendarEvent]
        let calendars: [CalendarInfo]
        do throws(AgentError) {
            (events, calendars) = try await context.stores.read {
                async let events = calendar.events(in: interval)
                async let calendars = calendar.calendars()
                return (try await events, try await calendars)
            }
        } catch {
            return .failure("Couldn't read the calendar. \(error.sentence)")
        }
        let meetings = (try? await context.stores.read { try await pipeline.meetings() }) ?? []
        let recorded = Set(meetings.compactMap(\.event))
        let sorted = events.sorted { ($0.isAllDay ? 0 : 1, $0.start) < ($1.isAllDay ? 0 : 1, $1.start) }
        let header = "\(clock.text(day)) (\(name)), \("event".plural(sorted.count))" + (sorted.isEmpty ? "." : ":")
        let names = Dictionary(calendars.map { ($0.id, $0.title) }, uniquingKeysWith: { first, _ in first })
        var lines = [header] + sorted.map { line($0, calendar: names[$0.calendar], recorded: recorded.contains($0.id), in: context) }
        let gaps = freeGaps(sorted, on: day, in: context)
        lines.append(gaps.isEmpty ? "No free gaps of 30 minutes or more." : "Free: " + gaps.joined(separator: ", "))
        return .ok(lines: lines, items: sorted.count)
    }

    private static func line(_ event: CalendarEvent, calendar: String?, recorded: Bool, in context: ToolContext) -> String {
        let time = event.isAllDay ? "all day" : context.clock.range(event.start, event.end)
        var parts = ["[\(context.ids.event(event.id))] \(time) \(event.title)"]
        if let calendar { parts.append(calendar) }
        let others = event.attendees.filter { !$0.isMe }.count
        if others > 0 { parts.append(others == 1 ? "1 person" : "\(others) people") }
        if let link = event.callLink { parts.append(CallText.name(link.service)) }
        if event.isDeclined { parts.append("declined") }
        if event.myRSVP == .tentative { parts.append("maybe") }
        if recorded { parts.append("recorded") }
        if let location = event.location, !location.isEmpty { parts.append(location) }
        return parts.joined(separator: " · ")
    }

    private static func freeGaps(_ events: [CalendarEvent], on day: Day, in context: ToolContext) -> [String] {
        let clock = context.clock
        guard let open = clock.at(dayStart, on: day), let close = clock.at(dayEnd, on: day) else { return [] }
        var cursor = day == clock.today ? max(open, clock.now()) : open
        var gaps: [String] = []
        let busy = events.filter { !$0.isAllDay && !$0.isDeclined && $0.end > cursor && $0.start < close }
        for event in busy {
            if event.start.timeIntervalSince(cursor) >= minimumGap { gaps.append(clock.range(cursor, event.start)) }
            cursor = max(cursor, event.end)
        }
        if close.timeIntervalSince(cursor) >= minimumGap { gaps.append(clock.range(cursor, close)) }
        return gaps
    }
}
