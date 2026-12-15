import Foundation

struct CaptureStressIteration: Encodable, Sendable {
    var index: Int
    var settleSeconds: Double
    var deafFirstMicrophone: Bool
    var outcome = "silent"
    var holds = false
    var sources: [String: String] = [:]
    var microphone = MicrophoneWatchReport()
    var errors: [String] = []
}
