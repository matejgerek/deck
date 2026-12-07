import Foundation

struct IncompletePiece: Codable, Hashable, Sendable {
    var start: Double
    var end: Double
    var speechSeconds: Double
    var words: Int
}
