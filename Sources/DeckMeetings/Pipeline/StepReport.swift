import DeckCore
import Foundation

struct StepReport: Codable, Hashable, Sendable {
    var step: PipelineStep
    var seconds: Double = 0
    var error: String?
    var errorCode: String?
    var httpStatus: Int?
    var attempt: Int?
    var willRetry: Bool?
    var costUSD: Double?
    var audioSeconds: Double?
    var pieces: Int?
    var cachedPieces: Int?
    var retriedPieces: Int?
    var incompletePieces: [IncompletePiece]?
    var languageHint: [String]?
    var usage: TranscriptionUsage?
    var pieceTurns: Int?
    var stitchedLines: Int?
    var fillersRemoved: Int?
    var vocabularyTerms: Int?
    var lines: Int?
    var words: Int?
    var speakers: Int?
    var meIdentified: Bool?
    var meScores: [Double]?
    var languages: [String]?
    var summaryPoints: Int?
    var suggestions: Int?
    var suggestionsForMe: Int?
    var suggestionsWithDue: Int?
    var namedSpeakers: Int?
}
