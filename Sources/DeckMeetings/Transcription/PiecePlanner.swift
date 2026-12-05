import Foundation

struct PiecePlanner: Sendable {
    let limits: TranscriptionLimits

    func ranges(for duration: Double) -> [(start: Double, end: Double)] {
        guard duration > limits.maximumPieceSeconds else { return [(0, duration)] }
        let overlap = limits.overlapSeconds
        let stride = max(1, limits.pieceSeconds - overlap)
        let count = Int(((duration - overlap) / stride).rounded(.up))
        let length = (duration + Double(count - 1) * overlap) / Double(count)
        return (0..<count).map { index in
            let start = Double(index) * (length - overlap)
            return (start, index == count - 1 ? duration : min(duration, start + length))
        }
    }
}
