import DeckCore
import EventKit
import Foundation
import os

public actor EventKitCalendarProvider: CalendarProvider {
    private let store: EKEventStore
    private let feed: ChangeFeed
    private let observer: NotificationToken
    private let selected: @Sendable () -> Set<CalendarID>?
    private let log = Logger(subsystem: "com.matejgerek.deck", category: "Calendar")
    private var lastStatus: EKAuthorizationStatus

    public init(
        selected: @escaping @Sendable () -> Set<CalendarID>? = { nil },
        debounce: Duration = .milliseconds(300),
        authorizationPoll: Duration = .seconds(2)
    ) {
        let store = EKEventStore()
        let feed = ChangeFeed(delay: debounce)
        self.store = store
        self.feed = feed
        self.selected = selected
        lastStatus = EKEventStore.authorizationStatus(for: .event)
        observer = NotificationToken(
            NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: store, queue: nil) { _ in
                feed.signal()
            }
        )
        feed.watchAuthorization(every: authorizationPoll)
    }

    public nonisolated var changes: AsyncStream<Void> { feed.stream() }

    public var health: Health {
        switch currentStatus() {
        case .fullAccess:
            if let selected = selected(), !selected.isEmpty,
               !store.calendars(for: .event).contains(where: { selected.contains(CalendarID($0.calendarIdentifier)) }) {
                return .degraded(reason: "None of the chosen calendars exist anymore")
            }
            return .ok
        case .notDetermined:
            return .unavailable(reason: "Calendar access hasn't been granted yet", fix: .inSettings("Allow calendar access in Settings"))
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

    public func requestAccess(timeout: Duration = .seconds(20)) async -> Bool {
        switch currentStatus() {
        case .fullAccess: return true
        case .notDetermined: break
        default: return false
        }
        let feed = feed
        let granted = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            let once = OnceContinuation(continuation)
            let deadline = Task {
                guard (try? await Task.sleep(for: timeout)) != nil else { return }
                once.resume(false)
            }
            store.requestFullAccessToEvents { granted, _ in
                once.resume(granted)
                deadline.cancel()
                if granted { feed.signal() }
            }
        }
        let status = currentStatus()
        log.notice("Calendar access request ended: \(EventKitMapping.name(status), privacy: .public)")
        return granted && status == .fullAccess
    }

    public func defaultCalendar() throws(CalendarError) -> CalendarID? {
        try ensureAccess()
        return store.defaultCalendarForNewEvents.map { CalendarID($0.calendarIdentifier) }
    }

    public func events(in interval: DateInterval) async throws -> [CalendarEvent] {
        try ensureAccess()
        var calendars: [EKCalendar]?
        if let selected = selected() {
            let chosen = store.calendars(for: .event).filter { selected.contains(CalendarID($0.calendarIdentifier)) }
            guard !chosen.isEmpty else { return [] }
            calendars = chosen
        }
        let predicate = store.predicateForEvents(withStart: interval.start, end: interval.end, calendars: calendars)
        return store.events(matching: predicate)
            .filter { $0.status != .canceled }
            .map(EventKitMapping.event)
            .sorted { ($0.isAllDay ? 0 : 1, $0.start, $0.title) < ($1.isAllDay ? 0 : 1, $1.start, $1.title) }
    }

    public func calendars() async throws -> [CalendarInfo] {
        try ensureAccess()
        return store.calendars(for: .event)
            .map(EventKitMapping.calendar)
            .sorted { ($0.source, $0.title) < ($1.source, $1.title) }
    }

    public func update(_ edit: EventEdit, span: EditSpan) async throws {
        try ensureAccess()
        let event = try EventLookup.event(edit.event, in: store)
        try EventEditing.ensureEditable(event)
        do {
            try EventEditing.apply(edit, to: event, span: span, in: store)
        } catch {
            store.reset()
            throw error
        }
        guard event.hasChanges else { return }
        try EventEditing.save(event, span: span, in: store)
        log.notice("Updated an event (\(span.rawValue, privacy: .public))")
        feed.signal()
    }

    public func create(_ draft: EventDraft) async throws -> EventID {
        try ensureAccess()
        guard draft.end >= draft.start else { throw CalendarError.invalidInterval }
        let calendar = try EventLookup.calendar(draft.calendar, in: store)
        let event = EKEvent(eventStore: store)
        event.title = draft.title
        event.startDate = draft.start
        event.endDate = draft.end
        event.calendar = calendar
        event.notes = draft.notes.isEmpty ? nil : draft.notes
        if calendar.supportedEventAvailabilities.contains(.busy) {
            event.availability = .busy
        }
        try EventEditing.save(event, span: .thisEvent, in: store)
        log.notice("Created an event")
        feed.signal()
        return EventKitMapping.id(event)
    }

    public func delete(_ event: EventID, span: EditSpan) async throws {
        try ensureAccess()
        let found = try EventLookup.event(event, in: store)
        try EventEditing.ensureEditable(found)
        try EventEditing.remove(found, span: span, in: store)
        log.notice("Deleted an event (\(span.rawValue, privacy: .public))")
        feed.signal()
    }

    private func ensureAccess() throws(CalendarError) {
        guard currentStatus() == .fullAccess else { throw .accessDenied }
    }

    private func currentStatus() -> EKAuthorizationStatus {
        let status = EKEventStore.authorizationStatus(for: .event)
        guard status != lastStatus else { return status }
        log.notice("Calendar access changed to \(EventKitMapping.name(status), privacy: .public)")
        lastStatus = status
        if status == .fullAccess {
            store.reset()
        }
        return status
    }
}
