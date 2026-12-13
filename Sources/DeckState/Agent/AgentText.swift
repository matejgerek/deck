import DeckCore
import Foundation

enum AgentText {
    static func oneLine(_ text: String) -> String {
        let flat = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard flat.count > lineLimit else { return flat }
        if let end = flat.firstRange(of: ". "), flat.distance(from: flat.startIndex, to: end.lowerBound) < lineLimit {
            return String(flat[..<end.lowerBound]) + "."
        }
        return String(flat.prefix(lineLimit - 1)) + "…"
    }

    static func count(_ number: Int, _ noun: String) -> String {
        number == 1 ? "1 \(noun)" : "\(number) \(noun)s"
    }

    static func message(for error: DictationError) -> String {
        switch error {
        case .notAuthorized: "Deck can't hear you. Allow Microphone and Speech Recognition in System Settings › Privacy."
        case .assetsMissing: "The speech model is still downloading. Try again in a minute."
        case .localeUnsupported: "Voice commands don't understand this language yet. Pick another in Settings."
        case .unavailable: "Speech recognition isn't available right now. Try again in a moment."
        case .audioFailed: "Couldn't hear the microphone. Check your input in Sound settings and try again."
        case .timedOut: "Speech recognition took too long. Try again."
        }
    }

    static func failure(_ error: AgentRunError?, kept: Int) -> String {
        let reason = switch error {
        case .claudeNotFound?: "Voice commands need one more setup step. Open Settings › Setup to finish it."
        case .endpointUnavailable?, .serverNotConnected?: "Deck couldn't start the command. Try again."
        case .timedOut?: "It stopped responding, so Deck ended it. Try again."
        case .cancelled?: "Stopped."
        case .failed?, .invalidOutput?, nil: "That didn't work. Try again."
        }
        guard kept > 0 else { return reason }
        return "\(reason) \(count(kept, "change")) stayed."
    }

    private static let lineLimit = 140
}
