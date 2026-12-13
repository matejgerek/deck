import DeckCore
import Foundation

public enum ActivityFolder {
    public static func defaultURL(isDevelopment: Bool) -> URL {
        let library = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appending(path: "Library", directoryHint: .isDirectory)
        return library
            .appending(path: "Logs", directoryHint: .isDirectory)
            .appending(path: isDevelopment ? "Deck-Dev" : "Deck", directoryHint: .isDirectory)
            .appending(path: "activity", directoryHint: .isDirectory)
    }

    public static func lastSequence(in folder: URL) -> Int {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        let days = names.compactMap { name -> Day? in
            guard name.hasSuffix(".jsonl") else { return nil }
            return Day(isoDate: String(name.dropLast(".jsonl".count)))
        }
        for day in days.sorted(by: >) {
            if let last = ActivityFileReader.events(in: fileURL(for: day, in: folder)).map(\.sequence).max() {
                return last
            }
        }
        return 0
    }

    static func fileURL(for day: Day, in folder: URL) -> URL {
        folder.appending(path: "\(day).jsonl", directoryHint: .notDirectory)
    }
}
