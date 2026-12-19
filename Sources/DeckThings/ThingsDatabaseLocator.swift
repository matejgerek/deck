import Foundation

public struct ThingsDatabaseLocator: Sendable {
    public var groupContainer: URL

    public init(groupContainer: URL = FileManager.default.homeDirectoryForCurrentUser
        .appending(path: "Library/Group Containers/JLMPQHK86H.com.culturedcode.ThingsMac", directoryHint: .isDirectory)) {
        self.groupContainer = groupContainer
    }

    public func databaseFolder() -> URL? {
        guard let entries = try? FileManager.default.contentsOfDirectory(at: groupContainer, includingPropertiesForKeys: nil) else {
            return nil
        }
        return entries
            .filter { $0.lastPathComponent.hasPrefix("ThingsData-") }
            .map { $0.appending(path: "Things Database.thingsdatabase", directoryHint: .isDirectory) }
            .compactMap { folder in Self.lastWrite(in: folder).map { (folder: folder, date: $0) } }
            .max { $0.date < $1.date }?
            .folder
    }

    private static func lastWrite(in folder: URL) -> Date? {
        guard let database = modificationDate(of: folder.appending(path: "main.sqlite")) else { return nil }
        return max(database, modificationDate(of: folder.appending(path: "main.sqlite-wal")) ?? database)
    }

    private static func modificationDate(of file: URL) -> Date? {
        let attributes = try? FileManager.default.attributesOfItem(atPath: file.path(percentEncoded: false))
        return attributes?[.modificationDate] as? Date
    }

    public func databaseFile() -> URL? {
        databaseFolder()?.appending(path: "main.sqlite")
    }
}
