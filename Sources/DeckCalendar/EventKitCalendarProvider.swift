import DeckCore
import EventKit
import Foundation
import os

public actor EventKitCalendarProvider: CalendarProvider {
    private let store: EKEventStore
    private let broadcaster = Broadcaster<Void>()
    private let observer: NotificationToken
    private let log = Logger(subsystem: "com.matejgerek.deck", category: "Calendar")

    public init() {
        let store = EKEventStore()
        let broadcaster = broadcaster
        self.store = store
        observer = NotificationToken(
            NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: store, queue: nil) { _ in
                broadcaster.send(())
            }
        )
    }

    public nonisolated var changes: AsyncStream<Void> { broadcaster.stream() }

    public var health: Health {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess:
            return .ok
        case .notDetermined:
            return .unavailable(reason: "Calendar access hasn't been granted yet", fix: HealthFix(title: "Allow calendar access"))
        default:
            return .unavailable(
                reason: "Deck can't read your calendars",
                fix: HealthFix(
                    title: "Open Privacy & Security › Calendars",
                    url: URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")
                )
            )
        }
    }

    public func requestAccess() async -> Bool {
        if EKEventStore.authorizationStatus(for: .event) == .fullAccess { return true }
        let granted = await withCheckedContinuation { continuation in
            store.requestFullAccessToEvents { granted, _ in
                continuation.resume(returning: granted)
            }
        }
        log.notice("Calendar access \(granted ? "granted" : "not granted", privacy: .public)")
        return granted
    }

    public func events(in interval: DateInterval) async throws -> [CalendarEvent] {
        guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else { throw CalendarError.accessDenied }
        let predicate = store.predicateForEvents(withStart: interval.start, end: interval.end, calendars: nil)
        return store.events(matching: predicate)
            .filter { $0.status != .canceled }
            .map(EventKitMapping.event)
            .sorted { ($0.isAllDay ? 0 : 1, $0.start, $0.title) < ($1.isAllDay ? 0 : 1, $1.start, $1.title) }
    }

    public func calendars() async throws -> [CalendarInfo] {
        guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else { throw CalendarError.accessDenied }
        return store.calendars(for: .event).map(EventKitMapping.calendar)
    }

    public func update(_ edit: EventEdit, span: EditSpan) async throws {
        throw CalendarError.notImplemented
    }

    public func create(_ draft: EventDraft) async throws -> EventID {
        throw CalendarError.notImplemented
    }

    public func delete(_ event: EventID, span: EditSpan) async throws {
        throw CalendarError.notImplemented
    }
}
