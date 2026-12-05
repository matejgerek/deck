import Foundation

public struct ThingsDatabaseLocator: Sendable {
    public var groupContainer: URL

    public init(groupContainer: URL = FileManager.default.homeDirectoryForCurrentUser
        .appending(path: "Library/Group Containers/JLMPQHK86H.com.culturedcode.ThingsMac", directoryHint: .isDirectory)) {
        self.groupContainer = groupContainer
    }

    public func databaseFolder() -> URL? {
        let files = FileManager.default
        guard let entries = try? files.contentsOfDirectory(at: groupContainer, includingPropertiesForKeys: nil) else {
            return nil
        }
        return entries
            .filter { $0.lastPathComponent.hasPrefix("ThingsData-") }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .map { $0.appending(path: "Things Database.thingsdatabase", directoryHint: .isDirectory) }
            .first { files.fileExists(atPath: $0.appending(path: "main.sqlite").path(percentEncoded: false)) }
    }

    public func databaseFile() -> URL? {
        databaseFolder()?.appending(path: "main.sqlite")
    }
}
