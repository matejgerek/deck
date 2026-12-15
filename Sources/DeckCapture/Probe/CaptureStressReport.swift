import Foundation

struct CaptureStressReport: Encodable, Sendable {
    var property = """
        The microphone either delivers audio at the end of every recording or is reported unavailable, and while \
        open it is never silent for longer than silenceBoundSeconds.
        """
    var seed: UInt64
    var secondsPerIteration: Int
    var silenceBoundSeconds: Double
    var reopensSilentMicrophone: Bool
    var violations = 0
    var iterations: [CaptureStressIteration] = []
}
