import DeckCore
import Foundation

enum CalendarProbeWrite {
    static let titlePrefix = "Deck test – safe to delete"

    static func run(_ provider: EventKitCalendarProvider, calendar requested: CalendarID?) async -> CalendarProbeWriteReport {
        var report = CalendarProbeWriteReport()
        guard let calendar = await writableCalendar(provider, requested: requested) else {
            report.steps.append(CalendarProbeStep(name: "chooseCalendar", ok: false, ms: 0, error: "no writable calendar"))
            return report
        }
        report.calendar = calendar.rawValue
        let hour = Calendar.current.dateInterval(of: .hour, for: Date())?.end ?? Date()
        let start = hour.addingTimeInterval(2 * 3_600)
        let title = "\(titlePrefix) \(ISO8601DateFormatter().string(from: Date()))"
        let draft = EventDraft(
            title: title,
            start: start,
            end: start.addingTimeInterval(1_800),
            calendar: calendar,
            notes: "Created by Deck --probe calendar write"
        )
        let moved = 15 * 60.0
        var created: EventID?

        report.steps.append(await CalendarProbeStep.measure("create") {
            created = try await provider.create(draft)
            return "id kind: \(created.map(kind) ?? "none")"
        })
        guard let id = created else { return report }

        report.steps.append(await CalendarProbeStep.measure("readBack") {
            try await verify(provider, id: id, title: title, start: draft.start, end: draft.end)
        })
        report.steps.append(await CalendarProbeStep.measure("move15Minutes") {
            try await provider.update(EventEdit(event: id, start: draft.start + moved, end: draft.end + moved), span: .thisEvent)
            return try await verify(provider, id: id, title: title, start: draft.start + moved, end: draft.end + moved)
        })
        let renamed = title + " (renamed)"
        report.steps.append(await CalendarProbeStep.measure("rename") {
            try await provider.update(EventEdit(event: id, title: renamed), span: .thisEvent)
            return try await verify(provider, id: id, title: renamed, start: draft.start + moved, end: draft.end + moved)
        })
        let delete = await CalendarProbeStep.measure("delete") {
            try await provider.delete(id, span: .thisEvent)
            guard try await find(provider, id: id, around: draft.start) == nil else {
                throw CalendarProbeFailure(description: "still present after delete")
            }
            return "gone"
        }
        report.steps.append(delete)
        report.cleanedUp = delete.ok
        return report
    }

    private static func writableCalendar(_ provider: EventKitCalendarProvider, requested: CalendarID?) async -> CalendarID? {
        guard let calendars = try? await provider.calendars().filter(\.isWritable) else { return nil }
        if let requested { return calendars.contains { $0.id == requested } ? requested : nil }
        if let preferred = try? await provider.defaultCalendar(), calendars.contains(where: { $0.id == preferred }) {
            return preferred
        }
        return calendars.first?.id
    }

    private static func verify(
        _ provider: EventKitCalendarProvider,
        id: EventID,
        title: String,
        start: Date,
        end: Date
    ) async throws -> String {
        guard let event = try await find(provider, id: id, around: start) else {
            throw CalendarProbeFailure(description: "not found by id")
        }
        var mismatches: [String] = []
        if event.title != title { mismatches.append("title") }
        if event.start != start { mismatches.append("start") }
        if event.end != end { mismatches.append("end") }
        if !event.attendees.isEmpty { mismatches.append("attendees") }
        guard mismatches.isEmpty else {
            throw CalendarProbeFailure(description: "mismatched: \(mismatches.joined(separator: ", "))")
        }
        return event.id == id ? "matches, id stable" : "matches, id changed"
    }

    private static func find(_ provider: EventKitCalendarProvider, id: EventID, around start: Date) async throws -> CalendarEvent? {
        let window = DateInterval(start: start.addingTimeInterval(-3 * 3_600), duration: 6 * 3_600)
        let identifier = EventIdentity.decode(id)?.identifier
        return try await provider.events(in: window).first {
            EventIdentity.decode($0.id)?.identifier == identifier && $0.title.hasPrefix(titlePrefix)
        }
    }

    private static func kind(_ id: EventID) -> String {
        EventIdentity.decode(id)?.occurrence == nil ? "single" : "occurrence"
    }
}
