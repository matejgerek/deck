import DeckMeetings
import Foundation

extension SecretFile {
    static func geminiKey() -> String? {
        SecretFile().read(.geminiAPIKey) ?? (BuildFlavor.isDevelopment ? GeminiKey.developmentFile() : nil)
    }
}
