import Foundation

struct RecordingJournal: Decodable, Hashable, Sendable {
    var phase: String?
    var channels: [String]?
    var segments: [RecordingJournalSegment]?

    var roles: [AudioRole]? {
        channels?.map { AudioRole(rawValue: $0) ?? .mixed }
    }

    static func read(in folder: URL) -> RecordingJournal? {
        guard let data = try? Data(contentsOf: folder.appending(path: "recording.json")) else { return nil }
        return try? JSONDecoder().decode(RecordingJournal.self, from: data)
    }
}
