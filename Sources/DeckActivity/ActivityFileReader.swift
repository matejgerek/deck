import DeckCore
import Foundation

enum ActivityFileReader {
    static func events(in file: URL) -> [ActivityEvent] {
        guard let data = try? Data(contentsOf: file) else { return [] }
        let decoder = JSONDecoder()
        return data.split(separator: UInt8(ascii: "\n")).compactMap { line in
            try? decoder.decode(ActivityEvent.self, from: Data(line))
        }
    }
}
