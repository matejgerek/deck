import Foundation

struct AppPaths: Sendable {
    let dataFolder: URL

    static var current: AppPaths {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appending(path: "Library/Application Support")
        return AppPaths(dataFolder: support.appending(path: BuildFlavor.isDevelopment ? "Deck-Dev" : "Deck", directoryHint: .isDirectory))
    }

    func folder(_ name: String) -> URL {
        let url = dataFolder.appending(path: name, directoryHint: .isDirectory)
        do {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        } catch {
            AppLog.app.error("Couldn't create the data folder \(name, privacy: .public): \(error.localizedDescription, privacy: .public)")
        }
        return url
    }
}
