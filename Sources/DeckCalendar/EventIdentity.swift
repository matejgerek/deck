import DeckCore
import Foundation

enum EventIdentity {
    private static let single = "single"

    static func encode(identifier: String, occurrence: Date?) -> EventID {
        let suffix = occurrence.map { String(Int64($0.timeIntervalSince1970)) } ?? single
        return EventID("\(identifier)@\(suffix)")
    }

    static func decode(_ id: EventID) -> (identifier: String, occurrence: Date?)? {
        guard let separator = id.rawValue.lastIndex(of: "@") else { return nil }
        let identifier = String(id.rawValue[..<separator])
        let suffix = id.rawValue[id.rawValue.index(after: separator)...]
        guard !identifier.isEmpty else { return nil }
        if suffix == single { return (identifier, nil) }
        guard let seconds = Int64(suffix) else { return nil }
        return (identifier, Date(timeIntervalSince1970: TimeInterval(seconds)))
    }
}
