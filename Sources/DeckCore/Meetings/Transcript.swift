import Foundation

public struct Transcript: Hashable, Sendable, Codable {
    public var lines: [TranscriptLine]

    public init(lines: [TranscriptLine]) {
        self.lines = lines
    }
}
