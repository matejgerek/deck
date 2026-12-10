import CryptoKit
import Foundation

enum PieceKey {
    static func make(start: Double, end: Double, layout: AudioLayout, gains: [AudioRole: Float], settings: String) -> String {
        var hasher = SHA256()
        for entry in layout.entries where entry.overlaps(start, end) {
            hasher.update(data: Data("\(entry.fingerprint)@\(String(format: "%.3f", entry.start))|".utf8))
        }
        let gainText = gains.keys.sorted { $0.rawValue < $1.rawValue }
            .map { "\($0.rawValue)=\(String(format: "%.2f", gains[$0] ?? 1))" }
            .joined(separator: ",")
        hasher.update(data: Data("\(String(format: "%.3f-%.3f", start, end))|\(gainText)|\(settings)".utf8))
        return hex(hasher.finalize())
    }

    static func hinted(_ key: String, languages: [String], vocabulary: TranscriptionVocabulary = TranscriptionVocabulary()) -> String {
        var hinted = key
        if !languages.isEmpty {
            hinted = hex(SHA256.hash(data: Data("\(hinted)|languages=\(languages.joined(separator: ","))".utf8)))
        }
        if !vocabulary.isEmpty {
            hinted = hex(SHA256.hash(data: Data("\(hinted)|vocabulary=\(vocabulary.keyText)".utf8)))
        }
        return hinted
    }

    private static func hex(_ digest: SHA256.Digest) -> String {
        digest.map { String(format: "%02x", $0) }.joined()
    }
}
