import DeckCore
import Foundation

struct ActivityFileWriter {
    let folder: URL
    private var day: Day?
    private var handle: FileHandle?

    init(folder: URL) {
        self.folder = folder
    }

    mutating func append(_ data: Data, day: Day) throws(ActivityError) {
        let file = ActivityFolder.fileURL(for: day, in: folder)
        if day != self.day || !FileManager.default.fileExists(atPath: file.path) {
            close()
        }
        let current: FileHandle
        if let handle {
            current = handle
        } else {
            current = try open(file, day: day)
        }
        let end = try? current.seekToEnd()
        do {
            try current.write(contentsOf: data)
        } catch {
            if let end { try? current.truncate(atOffset: end) }
            close()
            throw .writeFailed(path: file.path, reason: error.localizedDescription)
        }
    }

    mutating func close() {
        try? handle?.close()
        handle = nil
        day = nil
    }

    private mutating func open(_ file: URL, day: Day) throws(ActivityError) -> FileHandle {
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        } catch {
            throw .folderUnavailable(path: folder.path, reason: error.localizedDescription)
        }
        let descriptor = Darwin.open(file.path, O_WRONLY | O_APPEND | O_CREAT | O_CLOEXEC, 0o600)
        guard descriptor >= 0 else { throw .openFailed(path: file.path, code: errno) }
        fchmod(descriptor, 0o600)
        let opened = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        if Self.endsMidLine(file) {
            try? opened.write(contentsOf: Data([UInt8(ascii: "\n")]))
        }
        handle = opened
        self.day = day
        ActivityFolder.prune(folder, today: day)
        return opened
    }

    private static func endsMidLine(_ file: URL) -> Bool {
        guard let reader = try? FileHandle(forReadingFrom: file) else { return false }
        defer { try? reader.close() }
        guard let size = try? reader.seekToEnd(), size > 0 else { return false }
        try? reader.seek(toOffset: size - 1)
        return (try? reader.read(upToCount: 1)) != Data([UInt8(ascii: "\n")])
    }
}
