import DeckCore
import EventKit
import Foundation

public enum CalendarProbe {
    public static func run(_ arguments: [String]) async -> Int32 {
        let isWrite = arguments.first == "write"
        let provider = EventKitCalendarProvider()
        let access = await CalendarProbeStep.measure("requestAccess") {
            let granted = await provider.requestAccess(timeout: .seconds(20))
            let status = EventKitMapping.name(EKEventStore.authorizationStatus(for: .event))
            guard granted else { throw CalendarProbeFailure(description: "not granted (\(status))") }
            return status
        }
        var report = CalendarProbeReport(
            mode: isWrite ? "write" : "read",
            authorization: EventKitMapping.name(EKEventStore.authorizationStatus(for: .event)),
            access: access,
            health: await provider.health
        )
        if access.ok {
            await read(provider, into: &report)
            if isWrite {
                let requested = arguments.dropFirst().first.map { CalendarID($0) }
                report.write = await CalendarProbeWrite.run(provider, calendar: requested)
            }
        }
        output(report)
        let writeOK = report.write.map { $0.cleanedUp && $0.steps.allSatisfy(\.ok) } ?? true
        return access.ok && report.error == nil && report.today?.ok == true && writeOK ? 0 : 1
    }

    private static func read(_ provider: EventKitCalendarProvider, into report: inout CalendarProbeReport) async {
        do {
            report.calendars = CalendarProbeCalendars(try await provider.calendars())
        } catch {
            report.error = String(describing: error)
        }
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: Date())
        let day = DateInterval(start: start, end: calendar.date(byAdding: .day, value: 1, to: start) ?? start)
        var events: [CalendarEvent] = []
        report.today = await CalendarProbeStep.measure("todayEvents") {
            events = try await provider.events(in: day)
            return "\(events.count) events"
        }
        report.todayEvents = CalendarProbeToday(events)
        let week = DateInterval(start: start, end: calendar.date(byAdding: .day, value: 7, to: start) ?? start)
        if let upcoming = try? await provider.events(in: week) {
            report.nextSevenDays = CalendarProbeToday(upcoming, listed: false)
        }
    }

    private static func output(_ report: CalendarProbeReport) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(report) else { return }
        FileHandle.standardOutput.write(data + Data("\n".utf8))
    }
}
