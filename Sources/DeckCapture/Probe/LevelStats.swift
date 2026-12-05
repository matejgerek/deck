import DeckCore
import Foundation

struct LevelStats: Sendable {
    private(set) var micMax = 0.0
    private(set) var systemMax = 0.0
    private(set) var warnings = Set<RecordingWarning>()
    private var micSum = 0.0
    private var systemSum = 0.0
    private var samples = 0

    mutating func add(_ status: RecordingStatus) {
        guard status.isRecording else { return }
        micMax = max(micMax, status.micLevel)
        systemMax = max(systemMax, status.systemLevel)
        micSum += status.micLevel
        systemSum += status.systemLevel
        samples += 1
        warnings.formUnion(status.warnings)
    }

    var count: Int { samples }
    var micAverage: Double { samples > 0 ? micSum / Double(samples) : 0 }
    var systemAverage: Double { samples > 0 ? systemSum / Double(samples) : 0 }
}
