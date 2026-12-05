import Foundation

struct StitchedPiece: Hashable, Sendable {
    var start: Double
    var end: Double
    var turns: [PieceTurn]
}
