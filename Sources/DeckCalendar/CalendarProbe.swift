import DeckCore
import Foundation

public enum CalendarProbe {
    public static func run(_ arguments: [String]) async -> Int32 {
        let provider = EventKitCalendarProvider()
        _ = await provider.requestAccess()
        var report = CalendarProbeReport(health: await provider.health)
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: Date())
        let day = DateInterval(start: start, end: calendar.date(byAdding: .day, value: 1, to: start) ?? start)
        do {
            report.calendars = try await provider.calendars()
            report.events = try await provider.events(in: day)
        } catch {
            report.error = String(describing: error)
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(report) else { return 1 }
        FileHandle.standardOutput.write(data + Data("\n".utf8))
        return report.error == nil ? 0 : 1
    }
}
