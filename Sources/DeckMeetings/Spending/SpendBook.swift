import Foundation

struct SpendBook: Codable, Hashable, Sendable {
    var capUSD: Double?
    var totalUSD: Double
    var entries: [SpendEntry]
}
