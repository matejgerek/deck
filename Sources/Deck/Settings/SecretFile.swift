import DeckState
import Foundation

// Hub signs with a self-signed certificate that has no team ID, so the Keychain pins each item to the
// exact build that saved it and every update loses access. Secrets live in a file only this user can read.
struct SecretFile: SecretStore {
    var url = AppPaths.current.dataFolder.appending(path: "secrets.json")
    var keychain = Keychain()

    func contains(_ kind: SecretKind) -> Bool {
        read(kind) != nil
    }

    func read(_ kind: SecretKind) -> String? {
        if let value = stored()[kind.rawValue] { return value }
        return migrate(kind)
    }

    func save(_ value: String, for kind: SecretKind) throws {
        var values = stored()
        values[kind.rawValue] = value
        try write(values)
        try? keychain.remove(kind)
    }

    func remove(_ kind: SecretKind) throws {
        var values = stored()
        values[kind.rawValue] = nil
        try write(values)
        try? keychain.remove(kind)
    }

    private func migrate(_ kind: SecretKind) -> String? {
        guard let value = keychain.read(kind) else { return nil }
        do {
            try save(value, for: kind)
        } catch {
            AppLog.app.error("Couldn't move the \(kind.rawValue, privacy: .public) out of the Keychain")
        }
        return value
    }

    private func stored() -> [String: String] {
        guard let data = try? Data(contentsOf: url),
              let values = try? JSONDecoder().decode([String: String].self, from: data) else { return [:] }
        return values
    }

    private func write(_ values: [String: String]) throws {
        let manager = FileManager.default
        let folder = url.deletingLastPathComponent()
        let temporary = folder.appending(path: ".secrets-\(UUID().uuidString).json")
        do {
            try manager.createDirectory(at: folder, withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(values)
            let created = manager.createFile(
                atPath: temporary.path(percentEncoded: false), contents: data, attributes: [.posixPermissions: 0o600]
            )
            guard created else {
                throw SecretFileError.notWritten
            }
            if manager.fileExists(atPath: url.path(percentEncoded: false)) {
                _ = try manager.replaceItemAt(url, withItemAt: temporary)
            } else {
                try manager.moveItem(at: temporary, to: url)
            }
        } catch {
            try? manager.removeItem(at: temporary)
            throw SecretFileError.notWritten
        }
    }
}
