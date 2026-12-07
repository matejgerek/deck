import Foundation

public struct Transcript: Hashable, Sendable, Codable {
    public var lines: [TranscriptLine]
    public var incomplete: [Range<Duration>]

    public init(lines: [TranscriptLine], incomplete: [Range<Duration>] = []) {
        self.lines = lines
        self.incomplete = incomplete
    }
}
