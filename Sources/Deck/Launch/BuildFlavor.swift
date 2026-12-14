import Foundation

enum BuildFlavor {
    static var isDevelopment: Bool {
        Bundle.main.bundleIdentifier.map { $0.hasSuffix(".dev") } ?? true
    }

    static var bundleID: String {
        Bundle.main.bundleIdentifier ?? "com.matejgerek.deck.dev"
    }

    static var serverName: String {
        isDevelopment ? "deck-dev" : "deck"
    }
}
