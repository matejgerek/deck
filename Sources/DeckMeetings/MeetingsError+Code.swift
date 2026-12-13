import Foundation

extension MeetingsError {
    var code: String {
        switch self {
        case .meetingNotFound: "meeting_not_found"
        case .suggestionNotFound: "suggestion_not_found"
        case .noAudio: "no_audio"
        case .audioUnreadable: "audio_unreadable"
        case .audioExportFailed: "audio_export_failed"
        case .missingTranscript: "missing_transcript"
        case .missingAPIKey: "missing_api_key"
        case .budgetExceeded: "budget_exceeded"
        case .requestFailed: "request_failed"
        case .invalidResponse: "invalid_response"
        case .emptyTranscript: "empty_transcript"
        case .timedOut: "timed_out"
        case .claudeNotFound: "claude_not_found"
        case .extractorFailed: "extractor_failed"
        case .storage: "storage"
        }
    }
}
