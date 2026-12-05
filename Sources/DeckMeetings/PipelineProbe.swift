import DeckCore
import Foundation

public enum PipelineProbe {
    public static func run(_ arguments: [String]) async -> Int32 {
        let output = ["health": "unavailable", "error": "notImplemented"]
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(output) else { return 1 }
        FileHandle.standardOutput.write(data + Data("\n".utf8))
        return 2
    }
}
