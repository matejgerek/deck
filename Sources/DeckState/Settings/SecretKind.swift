import Foundation

public enum SecretKind: String, CaseIterable, Sendable, Identifiable {
    case geminiAPIKey = "gemini-api-key"
    case thingsAuthToken = "things-auth-token"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .geminiAPIKey: "Gemini API key"
        case .thingsAuthToken: "Things auth token"
        }
    }

    public var hint: String {
        switch self {
        case .geminiAPIKey: "Transcribes meetings. Create one at aistudio.google.com"
        case .thingsAuthToken: "Lets Deck edit to-dos. Things › Settings › General › Enable Things URLs › Manage"
        }
    }
}
