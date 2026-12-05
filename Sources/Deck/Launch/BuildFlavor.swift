import Foundation

enum BuildFlavor {
    static var isDevelopment: Bool {
        Bundle.main.bundleIdentifier.map { $0.hasSuffix(".dev") } ?? true
    }
}
