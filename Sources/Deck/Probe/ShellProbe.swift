import DeckState
import Foundation

@MainActor
enum ShellProbe {
    static func run(_ arguments: [String]) async -> Int32 {
        let settings = AppSettings()
        let keychain = Keychain()
        let secrets = SecretFile()
        var report: [String: Any] = [
            "bundleID": Bundle.main.bundleIdentifier ?? "none",
            "development": BuildFlavor.isDevelopment,
            "dataFolder": AppPaths.current.dataFolder.path,
            "hotKey": settings.hotKey.label,
            "appearance": settings.appearance.rawValue,
            "shownCalendars": settings.shownCalendarIDs.map { "\($0.count)" } ?? "all",
            "loginItem": "\(LoginItem().state)",
            "permissions": Dictionary(uniqueKeysWithValues: await PermissionReader.current().map { ($0.kind.rawValue, $0.state.rawValue) }),
            "secretsReadable": Dictionary(uniqueKeysWithValues: SecretKind.allCases.map { ($0.rawValue, secrets.contains($0)) }),
            "keychainLeftovers": Dictionary(uniqueKeysWithValues: SecretKind.allCases.map { ($0.rawValue, keychain.contains($0)) }),
        ]
        if arguments.contains("keychain") {
            report["keychainRoundTrip"] = roundTrip(keychain)
        }
        guard let data = try? JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys]) else { return 1 }
        FileHandle.standardOutput.write(data + Data("\n".utf8))
        return 0
    }

    private static func roundTrip(_ keychain: Keychain) -> Bool {
        let account = "deck-test-probe"
        let value = UUID().uuidString
        defer { try? keychain.remove(account: account) }
        guard (try? keychain.save(value, account: account)) != nil else { return false }
        return keychain.read(account: account) == value && keychain.contains(account: account)
    }
}
