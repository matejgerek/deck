import DeckState
import Foundation
import Security

struct Keychain: SecretStore {
    var service = BuildFlavor.isDevelopment ? "com.matejgerek.deck.dev" : "com.matejgerek.deck"

    func contains(_ kind: SecretKind) -> Bool {
        contains(account: kind.rawValue)
    }

    func read(_ kind: SecretKind) -> String? {
        read(account: kind.rawValue)
    }

    func save(_ value: String, for kind: SecretKind) throws {
        try save(value, account: kind.rawValue)
    }

    func remove(_ kind: SecretKind) throws {
        try remove(account: kind.rawValue)
    }

    func contains(account: String) -> Bool {
        var query = base(account)
        query[kSecReturnAttributes as String] = true
        return SecItemCopyMatching(query as CFDictionary, nil) == errSecSuccess
    }

    func read(account: String) -> String? {
        var query = base(account)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else {
            if status != errSecItemNotFound {
                AppLog.app.error("Couldn't read \(account, privacy: .public) from the Keychain: OSStatus \(status, privacy: .public)")
            }
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

    func save(_ value: String, account: String) throws {
        let data = Data(value.utf8)
        let update = SecItemUpdate(base(account) as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if update == errSecSuccess { return }
        guard update == errSecItemNotFound else { throw KeychainError(status: update) }
        var item = base(account)
        item[kSecValueData as String] = data
        let added = SecItemAdd(item as CFDictionary, nil)
        guard added == errSecSuccess else { throw KeychainError(status: added) }
    }

    func remove(account: String) throws {
        let status = SecItemDelete(base(account) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw KeychainError(status: status) }
    }

    private func base(_ account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }
}
