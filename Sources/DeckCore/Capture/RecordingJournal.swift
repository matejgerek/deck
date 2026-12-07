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
    public var tracks: [RecordingTrack]?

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

    public static func read(in folder: URL) throws -> RecordingJournal? {
        let url = folder.appending(path: fileName)
        guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else { return nil }
        return try decoder.decode(RecordingJournal.self, from: Data(contentsOf: url))
    }

    public func write(to folder: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(self).write(to: folder.appending(path: Self.fileName), options: .atomic)
    }

    private static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
