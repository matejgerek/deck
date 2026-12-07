import DeckCore
import Foundation

struct CaptureProbeReport: Encodable, Sendable {
    var health: Health
    var microphoneAuthorization: String
    var micInUseByOtherApp: Bool?
    var sources: [String: String] = [:]
    var statusUpdates = 0
    var segments = 0
    var durations: [Double] = []
    var channelPeaks: [[String: Double]] = []
    var journalPhase: String?
    var tracks: [RecordingTrack] = []
    var micLevel: [String: Double] = [:]
    var systemLevel: [String: Double] = [:]
    var warnings: [String] = []
    var errors: [String] = []
}
