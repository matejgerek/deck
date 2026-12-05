import Foundation

public enum RecordingWarning: String, Hashable, Sendable, Codable {
    case micSilent
    case systemAudioSilent
    case inputDeviceChanged
    case lowDiskSpace
    case microphoneUnavailable
    case systemAudioUnavailable
    case writeFailed
}
