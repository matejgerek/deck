import Foundation

public enum CaptureError: Error, Hashable, Sendable, CustomStringConvertible {
    case alreadyRecording
    case notRecording
    case folderUnavailable(String)
    case encoderFailed(String)
    case journalUnreadable(String)
    case systemAudioUnavailable(step: String, status: Int32)
    case microphoneUnavailable(String)
    case noSourceStarted
    case timedOut(String)

    public var description: String {
        switch self {
        case .alreadyRecording: "A recording is already running."
        case .notRecording: "No recording is running."
        case .folderUnavailable(let detail): "The meeting folder can't be written: \(detail)"
        case .encoderFailed(let detail): "The audio encoder failed: \(detail)"
        case .journalUnreadable(let detail): "The recording journal can't be read: \(detail)"
        case .systemAudioUnavailable(let step, let status): "\(step) failed (\(HAL.fourCC(status)))"
        case .microphoneUnavailable(let detail): "The microphone can't be opened: \(detail)"
        case .noSourceStarted: "Neither the microphone nor system audio could be started."
        case .timedOut(let step): "\(step) took too long."
        }
    }
}
