import DeckCore
import Foundation

public struct MeetingReference: Hashable, Sendable {
    public var title: String?
    public var id: MeetingID

    static let linkPrefix = "deck://meeting/"
    static let titlePrefix = "From "

    public static func split(_ notes: String) -> (reference: MeetingReference?, notes: String) {
        var lines = notes.components(separatedBy: .newlines)
        guard let linkIndex = lines.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces).hasPrefix(linkPrefix) }) else {
            return (nil, notes)
        }
        let rawID = lines[linkIndex].trimmingCharacters(in: .whitespaces).dropFirst(linkPrefix.count)
        let id = String(rawID.prefix { !$0.isWhitespace && $0 != "/" })
        guard !id.isEmpty else { return (nil, notes) }
        var title: String?
        lines.remove(at: linkIndex)
        if linkIndex > 0, lines[linkIndex - 1].hasPrefix(titlePrefix) {
            title = String(lines[linkIndex - 1].dropFirst(titlePrefix.count)).trimmingCharacters(in: .whitespaces)
            lines.remove(at: linkIndex - 1)
        }
        let rest = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        return (MeetingReference(title: title, id: MeetingID(id)), rest)
    }

    public var block: String {
        let link = Self.linkPrefix + id.rawValue
        guard let title, !title.isEmpty else { return link }
        return Self.titlePrefix + title + "\n" + link
    }

    public func joined(to notes: String) -> String {
        let text = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? block : text + "\n\n" + block
    }
}
