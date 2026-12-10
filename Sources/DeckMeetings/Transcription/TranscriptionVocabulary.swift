import Foundation

struct TranscriptionVocabulary: Hashable, Sendable {
    static let maximumTerms = 100
    static let minimumTitleWord = 3

    var terms: [String] = []

    init(terms: [String] = []) {
        self.terms = terms
    }

    init(people: [String], userName: String?, title: String) {
        var candidates: [String] = []
        for person in [userName].compactMap(\.self) + people {
            let name = Self.name(person)
            guard !name.isEmpty else { continue }
            candidates.append(name)
            let parts = name.split(separator: " ").map(String.init)
            if parts.count > 1 { candidates += parts }
        }
        candidates += title
            .components(separatedBy: CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-'’")).inverted)
            .filter { $0.count >= Self.minimumTitleWord && $0.allSatisfy { $0.isLetter || "-'’".contains($0) } }
        var seen = Set<String>()
        terms = candidates
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && seen.insert($0.lowercased()).inserted }
            .prefix(Self.maximumTerms)
            .map(\.self)
    }

    var isEmpty: Bool { terms.isEmpty }

    var keyText: String { terms.joined(separator: ",") }

    private static func name(_ person: String) -> String {
        let trimmed = person.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.contains("@") else { return trimmed }
        guard let local = trimmed.split(separator: "@").first else { return "" }
        let parts = local.split(whereSeparator: { ".-_".contains($0) }).filter { $0.allSatisfy(\.isLetter) }
        guard parts.count > 1 else { return "" }
        return parts.map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined(separator: " ")
    }
}
