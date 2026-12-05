import CoreGraphics
import DeckCore
import EventKit
import Foundation

enum EventKitMapping {
    static func event(_ event: EKEvent) -> CalendarEvent {
        let attendees = (event.attendees ?? []).filter(isPerson).map(attendee)
        return CalendarEvent(
            id: id(event),
            title: event.title ?? "",
            start: event.startDate,
            end: event.endDate,
            isAllDay: event.isAllDay,
            calendar: CalendarID(event.calendar?.calendarIdentifier ?? ""),
            location: event.location.flatMap { $0.isEmpty ? nil : $0 },
            attendees: attendees,
            organizer: event.organizer.map(attendee),
            callLink: CallLinkFinder.find(in: event),
            isRecurring: isRecurring(event),
            isEditable: isEditable(event),
            isDeclined: event.attendees?.first(where: \.isCurrentUser)?.participantStatus == .declined
        )
    }

    static func isEditable(_ event: EKEvent) -> Bool {
        guard event.calendar?.allowsContentModifications == true else { return false }
        guard let organizer = event.organizer else { return true }
        return organizer.isCurrentUser
    }

    static func id(_ event: EKEvent) -> EventID {
        let identifier = event.eventIdentifier ?? event.calendarItemIdentifier
        let occurrence = isRecurring(event) ? event.occurrenceDate ?? event.startDate : nil
        return EventIdentity.encode(identifier: identifier, occurrence: occurrence)
    }

    static func isRecurring(_ event: EKEvent) -> Bool {
        event.hasRecurrenceRules || event.isDetached
    }

    static func isPerson(_ participant: EKParticipant) -> Bool {
        participant.participantType != .room && participant.participantType != .resource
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

    static func name(_ status: EKAuthorizationStatus) -> String {
        switch status {
        case .notDetermined: "notDetermined"
        case .restricted: "restricted"
        case .denied: "denied"
        case .fullAccess: "fullAccess"
        case .writeOnly: "writeOnly"
        @unknown default: "unknown"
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
