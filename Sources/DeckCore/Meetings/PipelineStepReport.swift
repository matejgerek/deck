import Foundation

public struct PipelineStepReport: Hashable, Sendable, Codable {
    public var meeting: MeetingID
    public var step: PipelineStep
    public var attempt: Int
    public var error: String?
    public var httpStatus: Int?
    public var willRetry: Bool
    public var duration: Duration
    public var audio: Duration?
    public var costUSD: Double?
    public var pieces: Int?
    public var retriedPieces: Int?
    public var speakers: Int?
    public var words: Int?
    public var suggestions: Int?

    public init(
        meeting: MeetingID,
        step: PipelineStep,
        attempt: Int,
        error: String? = nil,
        httpStatus: Int? = nil,
        willRetry: Bool = false,
        duration: Duration,
        audio: Duration? = nil,
        costUSD: Double? = nil,
        pieces: Int? = nil,
        retriedPieces: Int? = nil,
        speakers: Int? = nil,
        words: Int? = nil,
        suggestions: Int? = nil
    ) {
        self.meeting = meeting
        self.step = step
        self.attempt = attempt
        self.error = error
        self.httpStatus = httpStatus
        self.willRetry = willRetry
        self.duration = duration
        self.audio = audio
        self.costUSD = costUSD
        self.pieces = pieces
        self.retriedPieces = retriedPieces
        self.speakers = speakers
        self.words = words
        self.suggestions = suggestions
    }
}
