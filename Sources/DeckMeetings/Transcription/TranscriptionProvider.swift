import Foundation

protocol TranscriptionProvider: Sendable {
    var name: String { get }
    var limits: TranscriptionLimits { get }
    var settingsKey: String { get }
    var isReady: Bool { get }
    func cached(_ piece: TranscriptionPiece) async -> PieceTranscript?
    func transcribe(_ piece: TranscriptionPiece, audio: URL) async throws(MeetingsError) -> PieceTranscript
}
