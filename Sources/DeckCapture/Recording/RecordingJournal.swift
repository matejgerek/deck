import Foundation

public struct RecordingJournal: Hashable, Sendable, Codable {
    public static let fileName = "recording.json"

    public var version = 1
    public var phase: RecordingPhase
    public var startedAt: Date
    public var updatedAt: Date
    public var sampleRate: Double
    public var channels: [String]
    public var segmentSeconds: Int
    public var segments: [RecordingSegment]
    public var inProgress: String?
    public var inProgressStartedAt: Date?

    public init(startedAt: Date, sampleRate: Double, segmentSeconds: Int) {
        phase = .recording
        self.startedAt = startedAt
        updatedAt = startedAt
        self.sampleRate = sampleRate
        channels = ["mic", "system"]
        self.segmentSeconds = segmentSeconds
        segments = []
    }

    public static func fileName(forSegment index: Int) -> String {
        String(format: "%04d.m4a", index)
    }

    static func partialFileName(forSegment index: Int) -> String {
        String(format: "%04d.partial.m4a", index)
    }

    static func shadowFileName(forSegment index: Int) -> String {
        String(format: "%04d.partial.aac", index)
    }

    static func load(from folder: URL) throws(CaptureError) -> RecordingJournal? {
        let url = folder.appendingPathComponent(fileName)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(RecordingJournal.self, from: Data(contentsOf: url))
        } catch {
            throw .journalUnreadable(error.localizedDescription)
        }
    }

    func save(to folder: URL) throws(CaptureError) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        do {
            try encoder.encode(self).write(to: folder.appendingPathComponent(Self.fileName), options: .atomic)
        } catch {
            throw .folderUnavailable(error.localizedDescription)
        }
    }
}
