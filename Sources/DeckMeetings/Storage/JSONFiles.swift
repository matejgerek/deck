import Foundation

enum JSONFiles {
    static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    static func write(_ value: some Encodable, to url: URL) throws(MeetingsError) {
        do {
            let data = try encoder().encode(value)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
        } catch {
            throw .storage("Writing \(url.lastPathComponent): \(error)")
        }
    }

    static func read<Value: Decodable>(_ type: Value.Type, from url: URL) throws(MeetingsError) -> Value? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        do {
            return try decoder().decode(type, from: Data(contentsOf: url))
        } catch {
            throw .storage("Reading \(url.lastPathComponent): \(error)")
        }
    }
}
