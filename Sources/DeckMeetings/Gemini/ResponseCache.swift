import Foundation

struct ResponseCache: Sendable {
    let directory: URL
    var lifetime: TimeInterval? = 30 * 86_400

    func load(_ key: String) -> CachedResponse? {
        return (try? JSONFiles.read(CachedResponse.self, from: url(key))).flatMap { $0 }
    }

    func save(_ response: CachedResponse, for key: String) {
        do {
            try JSONFiles.write(response, to: url(key))
        } catch {
            MeetingsLog.logger.error("Transcription cache not saved: \(error.reason, privacy: .public)")
        }
        removeExpired()
    }

    private func removeExpired() {
        guard let lifetime else { return }
        let files = FileManager.default
        let oldest = Date().addingTimeInterval(-lifetime)
        let entries = (try? files.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        for entry in entries where entry.pathExtension == "json" {
            guard let modified = try? entry.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate,
                  modified < oldest else { continue }
            try? files.removeItem(at: entry)
        }
    }

    private func url(_ key: String) -> URL {
        directory.appending(path: "\(key).json")
    }
}
