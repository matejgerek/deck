import DeckCalendar
import DeckCore
import DeckThings
import Foundation

enum Probe {
    static func run(_ kind: ProbeKind) async -> Int32 {
        switch kind {
        case .things:
            let provider = ThingsTodoProvider()
            return emit(await capture(health: await provider.health) { try await provider.today() })
        case .calendar:
            let provider = EventKitCalendarProvider()
            _ = await provider.requestAccess()
            let calendar = Calendar.current
            let start = calendar.startOfDay(for: Date())
            let day = DateInterval(start: start, end: calendar.date(byAdding: .day, value: 1, to: start) ?? start)
            return emit(await capture(health: await provider.health) {
                CalendarProbeContent(calendars: try await provider.calendars(), events: try await provider.events(in: day))
            })
        case .capture, .pipeline:
            let output = ProbeOutput<String>(health: .unavailable(reason: "Not built yet", fix: nil), content: nil, error: "notImplemented")
            return emit(output)
        }
    }

    private static func capture<Content: Encodable>(
        health: Health,
        _ read: () async throws -> Content
    ) async -> ProbeOutput<Content> {
        do {
            return ProbeOutput(health: health, content: try await read(), error: nil)
        } catch {
            return ProbeOutput(health: health, content: nil, error: String(describing: error))
        }
    }

    private static func emit<Content: Encodable>(_ output: ProbeOutput<Content>) -> Int32 {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(output) else { return 1 }
        FileHandle.standardOutput.write(data)
        FileHandle.standardOutput.write(Data("\n".utf8))
        return output.error == nil ? 0 : 1
    }
}
