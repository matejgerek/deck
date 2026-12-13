import Foundation

struct ProblemList: Error, Sendable {
    var lines: [String] = []

    var isEmpty: Bool { lines.isEmpty }

    mutating func add(_ item: String, _ problem: String) {
        lines.append("\(item): \(problem)")
    }
}
