import DeckCore
import Foundation

extension Meeting {
    private static let audioExtensions: Set<String> = ["m4a", "aac", "mp3", "wav", "caf", "aif", "aiff"]

    var hasRecordedAudio: Bool {
        let keys: [URLResourceKey] = [.fileSizeKey]
        let files = (try? FileManager.default.contentsOfDirectory(at: audioFolder, includingPropertiesForKeys: keys)) ?? []
        return files.contains { file in
            guard Self.audioExtensions.contains(file.pathExtension.lowercased()) else { return false }
            let size = (try? file.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
            return size > 0
        }
    }
}
