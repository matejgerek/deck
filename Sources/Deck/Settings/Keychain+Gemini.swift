import DeckMeetings
import Foundation

extension Keychain {
    static func geminiKey() -> String? {
        Keychain().read(.geminiAPIKey) ?? (BuildFlavor.isDevelopment ? GeminiKey.developmentFile() : nil)
    }
}
