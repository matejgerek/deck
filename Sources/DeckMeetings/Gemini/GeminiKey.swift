import Foundation

public enum GeminiKey {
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
