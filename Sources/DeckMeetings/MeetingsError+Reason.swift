import Foundation

extension MeetingsError {
    var reason: String {
        switch self {
        case .meetingNotFound: "The meeting is missing"
        case .suggestionNotFound: "The suggested to-do is missing"
        case .noAudio: "No audio was recorded"
        case .audioUnreadable: "The audio could not be read"
        case .audioExportFailed: "The audio could not be prepared"
        case .missingTranscript: "There is no transcript yet"
        case .missingAPIKey: "Add a Gemini API key"
        case .budgetExceeded: "The transcription budget is used up"
        case .requestFailed(let status, _): "Transcription failed (HTTP \(status))"
        case .invalidResponse: "Transcription returned an unexpected answer"
        case .emptyTranscript: "No speech was found"
        case .timedOut(let step): "The \(step.rawValue) took too long"
        case .claudeNotFound: "The claude command was not found"
        case .extractorFailed: "The summary could not be made"
        case .storage: "The meeting could not be saved"
        }
    }

    static func wrap(_ error: any Error) -> MeetingsError {
        if let error = error as? MeetingsError { return error }
        if error is CancellationError { return .storage("cancelled") }
        return .storage(String(describing: error))
    }
}
