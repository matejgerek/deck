import DeckCore
import Foundation

extension RecordingJournal {
    static func partialFileName(forSegment index: Int) -> String {
        String(format: "%04d.partial.m4a", index)
    }

    static func shadowFileName(forSegment index: Int) -> String {
        String(format: "%04d.partial.aac", index)
    }

    static func load(from folder: URL) throws(CaptureError) -> RecordingJournal? {
        do {
            return try read(in: folder)
        } catch {
            throw .journalUnreadable(error.localizedDescription)
        }
    }

    func save(to folder: URL) throws(CaptureError) {
        do {
            try write(to: folder)
        } catch {
            throw .folderUnavailable(error.localizedDescription)
        }
    }
}
