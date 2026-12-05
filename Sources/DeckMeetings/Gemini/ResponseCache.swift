import Foundation

struct ResponseCache: Sendable {
    let directory: URL

    func load(_ key: String) -> CachedResponse? {
        return (try? JSONFiles.read(CachedResponse.self, from: url(key))).flatMap { $0 }
    }

    func save(_ response: CachedResponse, for key: String) {
        do {
            try JSONFiles.write(response, to: url(key))
        } catch {
            MeetingsLog.logger.error("Transcription cache not saved: \(error.reason, privacy: .public)")
        }
    }

    private func url(_ key: String) -> URL {
        directory.appending(path: "\(key).json")
    }
}
