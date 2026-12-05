import CoreGraphics
import DeckCore
import EventKit
import Foundation

enum EventKitMapping {
    static func event(_ event: EKEvent) -> CalendarEvent {
        let identifier = event.eventIdentifier ?? event.calendarItemIdentifier
        let attendees = (event.attendees ?? []).map(attendee)
        return CalendarEvent(
            id: EventIdentity.encode(identifier: identifier, occurrence: event.occurrenceDate ?? event.startDate),
            title: event.title ?? "",
            start: event.startDate,
            end: event.endDate,
            isAllDay: event.isAllDay,
            calendar: CalendarID(event.calendar?.calendarIdentifier ?? ""),
            location: event.location.flatMap { $0.isEmpty ? nil : $0 },
            attendees: attendees,
            organizer: event.organizer.map(attendee),
            callLink: CallLink.detect(in: [event.url?.absoluteString, event.location, event.notes]),
            isRecurring: event.hasRecurrenceRules || event.isDetached
        )
    }

    static func calendar(_ calendar: EKCalendar) -> CalendarInfo {
        CalendarInfo(
            id: CalendarID(calendar.calendarIdentifier),
            title: calendar.title,
            source: calendar.source?.title ?? "",
            color: color(calendar.cgColor),
            isWritable: calendar.allowsContentModifications
        )
    }

    static func attendee(_ participant: EKParticipant) -> Attendee {
        let address = participant.url.absoluteString
        let email = address.lowercased().hasPrefix("mailto:") ? String(address.dropFirst("mailto:".count)) : nil
        return Attendee(
            name: participant.name ?? email ?? "",
            email: email,
            rsvp: rsvp(participant.participantStatus),
            isMe: participant.isCurrentUser
        )
    }

    static func rsvp(_ status: EKParticipantStatus) -> RSVP {
        switch status {
        case .pending: .pending
        case .accepted: .accepted
        case .tentative: .tentative
        case .declined: .declined
        default: .unknown
        }
    }

    static func color(_ color: CGColor?) -> CalendarColor {
        let fallback = CalendarColor(red: 0.5, green: 0.5, blue: 0.5)
        guard let color, let srgb = CGColorSpace(name: CGColorSpace.sRGB),
              let converted = color.converted(to: srgb, intent: .defaultIntent, options: nil),
              let parts = converted.components, parts.count >= 3 else { return fallback }
        return CalendarColor(red: Double(parts[0]), green: Double(parts[1]), blue: Double(parts[2]))
    }
}
