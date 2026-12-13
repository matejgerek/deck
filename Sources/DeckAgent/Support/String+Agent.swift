import Foundation

extension String {
    var capitalizedFirst: String {
        prefix(1).uppercased() + dropFirst()
    }

    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func quoted() -> String {
        "“\(self)”"
    }

    func clipped(_ limit: Int) -> String {
        count <= limit ? self : String(prefix(limit - 1)) + "…"
    }

    func plural(_ count: Int) -> String {
        count == 1 ? "1 \(self)" : "\(count) \(self)s"
    }
}
