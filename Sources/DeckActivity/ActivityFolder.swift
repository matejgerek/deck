import DeckCore
import Foundation

public enum ActivityFolder {
    private static let retentionDays = 30

    public static func defaultURL(isDevelopment: Bool) -> URL {
        let library = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appending(path: "Library", directoryHint: .isDirectory)
        return library
            .appending(path: "Logs", directoryHint: .isDirectory)
            .appending(path: isDevelopment ? "Deck-Dev" : "Deck", directoryHint: .isDirectory)
            .appending(path: "activity", directoryHint: .isDirectory)
    }

    public static func lastSequence(in folder: URL) -> Int {
        for day in loggedDays(in: folder).sorted(by: >) {
            let url = fileURL(for: day, in: folder)
            if let last = lastSequence(inFile: url) { return last }
            if let last = ActivityFileReader.events(in: url).map(\.sequence).max() { return last }
        }
        return 0
    }

    static func prune(_ folder: URL, today: Day) {
        guard let oldestKept = today.adding(days: 1 - retentionDays) else { return }
        for day in loggedDays(in: folder) where day < oldestKept {
            let file = fileURL(for: day, in: folder)
            do {
                try FileManager.default.removeItem(at: file)
            } catch {
                ActivityOSLog.logger.error("Cannot remove \(file.path, privacy: .public): \(error, privacy: .public)")
            }
        }
    }

    private static func loggedDays(in folder: URL) -> [Day] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        return names.compactMap { name in
            guard name.hasSuffix(".jsonl") else { return nil }
            return Day(isoDate: String(name.dropLast(".jsonl".count)))
        }
    }

    private static func lastSequence(inFile url: URL) -> Int? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        guard let size = try? handle.seekToEnd(), size > 0 else { return nil }
        let tailBytes: UInt64 = 16_384
        let start = size > tailBytes ? size - tailBytes : 0
        try? handle.seek(toOffset: start)
        guard let data = try? handle.readToEnd(), !data.isEmpty else { return nil }
        let decoder = JSONDecoder()
        let lines = data.split(separator: UInt8(ascii: "\n"))
        let candidates = start > 0 ? lines.dropFirst() : lines[...]
        for line in candidates.reversed() {
            if let event = try? decoder.decode(ActivityEvent.self, from: Data(line)) {
                return event.sequence
            }
        }
        return nil
    }

    static func fileURL(for day: Day, in folder: URL) -> URL {
        folder.appending(path: "\(day).jsonl", directoryHint: .notDirectory)
    }
}
