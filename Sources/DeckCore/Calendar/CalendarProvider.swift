import Foundation

public protocol CalendarProvider: Sendable {
    var changes: AsyncStream<Void> { get }
    var health: Health { get async }
    func events(in interval: DateInterval) async throws -> [CalendarEvent]
    func calendars() async throws -> [CalendarInfo]
    func update(_ edit: EventEdit, span: EditSpan) async throws
    func create(_ draft: EventDraft) async throws -> EventID
    func delete(_ event: EventID, span: EditSpan) async throws
}
