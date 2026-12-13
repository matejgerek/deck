import DeckCore
import Foundation

enum DeadlineInput: Hashable, Sendable {
    case clear
    case text(String)

    static func decode<Key: CodingKey>(_ container: KeyedDecodingContainer<Key>, key: Key) throws -> DeadlineInput? {
        guard container.contains(key) else { return nil }
        if try container.decodeNil(forKey: key) { return .clear }
        let text = try container.decode(String.self, forKey: key)
        return ["", "none", "clear", "null", "no deadline"].contains(text.trimmed.lowercased()) ? .clear : .text(text)
    }

    func change(with clock: AgentClock) -> DeadlineChange? {
        switch self {
        case .clear: .clear
        case let .text(text): clock.day(text).map(DeadlineChange.set)
        }
    }
}
