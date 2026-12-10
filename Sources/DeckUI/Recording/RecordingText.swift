import DeckCore
import DeckState
import Foundation

enum RecordingText {
    static func warning(_ warning: RecordingWarning) -> String {
        switch warning {
        case .micSilent: "Microphone is silent"
        case .systemAudioSilent: "No system audio"
        case .inputDeviceChanged: "Input device changed"
        case .lowDiskSpace: "Low disk space"
        case .microphoneUnavailable: "Microphone isn't recording"
        case .systemAudioUnavailable: "Only your microphone is recording"
        case .writeFailed: "Recording can't be saved"
        }
    }

    static func failure(_ failure: RecordingFailure) -> String {
        switch failure {
        case let .start(reason): reason
        case .stop: "Couldn't stop the recording cleanly"
        case let .processing(step, _): step == .transcript ? "Couldn't finish the transcript" : "Couldn't finish the summary"
        }
    }

    static func ending(_ reason: RecordingEndingReason) -> String {
        switch reason {
        case .callEnded: "Call ended?"
        case .meetingOver: "Meeting ended?"
        }
    }

    static func suggestions(_ count: Int) -> String {
        count == 1 ? "1 suggested to-do" : "\(count) suggested to-dos"
    }
}
