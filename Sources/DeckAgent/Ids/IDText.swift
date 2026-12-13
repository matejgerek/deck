import Foundation

struct IDText: Hashable, Sendable {
    var kind: AgentIDKind?
    var code: String
    var index: Int?

    init?(_ text: String) {
        let cleaned = text.trimmingCharacters(in: CharacterSet(charactersIn: " \n\t[]\"'`"))
        var body = Substring(cleaned)
        if let colon = cleaned.firstIndex(of: ":") {
            let prefix = cleaned[..<colon].lowercased()
            kind = AgentIDKind(rawValue: prefix == "to-do" ? "todo" : prefix)
            guard kind != nil else { return nil }
            body = cleaned[cleaned.index(after: colon)...]
        }
        if let dot = body.firstIndex(of: ".") {
            guard let index = Int(body[body.index(after: dot)...]), index > 0 else { return nil }
            self.index = index - 1
            body = body[..<dot]
        }
        guard let code = ShortCode.normalize(String(body)) else { return nil }
        self.code = code
    }
}
