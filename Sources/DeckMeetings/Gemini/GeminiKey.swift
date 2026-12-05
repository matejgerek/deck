import Foundation
import Security

public enum GeminiKey {
    public static let service = "com.matejgerek.deck"
    public static let account = "gemini-api-key"

    public static func keychain() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess, let data = item as? Data else { return nil }
        return trimmed(String(decoding: data, as: UTF8.self))
    }

    public static func developmentFile() -> String? {
        let url = FileManager.default.homeDirectoryForCurrentUser.appending(path: ".config/deck/gemini_api_key")
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        return trimmed(text)
    }

    private static func trimmed(_ text: String) -> String? {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }
}
