import DeckCore
import Foundation

enum EventIdentity {
    static func encode(identifier: String, occurrence: Date) -> EventID {
        EventID("\(identifier)@\(Int64(occurrence.timeIntervalSince1970))")
    }

    static func decode(_ id: EventID) -> (identifier: String, occurrence: Date)? {
        guard let separator = id.rawValue.lastIndex(of: "@"),
              let seconds = Int64(id.rawValue[id.rawValue.index(after: separator)...]) else { return nil }
        let identifier = String(id.rawValue[..<separator])
        guard !identifier.isEmpty else { return nil }
        return (identifier, Date(timeIntervalSince1970: TimeInterval(seconds)))
    }
}
