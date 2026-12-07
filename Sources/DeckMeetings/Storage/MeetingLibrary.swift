import DeckCore
import Foundation

struct MeetingLibrary: Sendable {
    let base: URL

    var meetingsURL: URL { base.appending(path: "Meetings", directoryHint: .isDirectory) }
    var databaseURL: URL { base.appending(path: "deck.sqlite") }
    var cacheURL: URL { base.appending(path: "Cache", directoryHint: .isDirectory) }
    var spendURL: URL { base.appending(path: "spend.json") }

    func folder(_ id: MeetingID) -> MeetingFolder {
        MeetingFolder(url: meetingsURL.appending(path: id.rawValue, directoryHint: .isDirectory))
    }

    func folders() -> [MeetingFolder] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: meetingsURL.path)) ?? []
        return names.sorted().compactMap { name in
            let folder = MeetingFolder(url: meetingsURL.appending(path: name, directoryHint: .isDirectory))
            return FileManager.default.fileExists(atPath: folder.meetingURL.path) ? folder : nil
        }
    }

    func newID(start: Date) -> MeetingID {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd-HHmmss"
        let suffix = UUID().uuidString.prefix(6).lowercased()
        return MeetingID("\(formatter.string(from: start))-\(suffix)")
    }
}
