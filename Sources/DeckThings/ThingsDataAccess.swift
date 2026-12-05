import Foundation

public enum ThingsDataAccess: Sendable, Equatable {
    case readable
    case blocked
    case notOpened
    case notInstalled
}

extension ThingsDatabaseLocator {
    public func access(appPath: String = "/Applications/Things3.app") -> ThingsDataAccess {
        let files = FileManager.default
        do {
            _ = try files.contentsOfDirectory(at: groupContainer, includingPropertiesForKeys: nil)
        } catch {
            if Self.isPermissionError(error) { return .blocked }
            return files.fileExists(atPath: appPath) ? .notOpened : .notInstalled
        }
        guard let file = databaseFile() else {
            return files.fileExists(atPath: appPath) ? .notOpened : .notInstalled
        }
        do {
            let handle = try FileHandle(forReadingFrom: file)
            try handle.close()
            return .readable
        } catch {
            return Self.isPermissionError(error) ? .blocked : .notOpened
        }
    }

    static func isPermissionError(_ error: any Error) -> Bool {
        let nsError = error as NSError
        if nsError.domain == NSCocoaErrorDomain, nsError.code == NSFileReadNoPermissionError { return true }
        let posix = (nsError.userInfo[NSUnderlyingErrorKey] as? NSError) ?? nsError
        return posix.domain == NSPOSIXErrorDomain && [Int(EPERM), Int(EACCES)].contains(posix.code)
    }
}
