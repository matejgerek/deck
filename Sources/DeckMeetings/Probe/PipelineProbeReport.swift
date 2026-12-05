import DeckCore
import Foundation

struct PipelineProbeReport: Codable, Sendable {
    var health: Health?
    var meeting: String?
    var transcriber: String?
    var extractor: String?
    var excerptSeconds: Double?
    var audioSeconds: Double?
    var transcriptSeconds: Double?
    var transcriptToAudioRatio: Double?
    var summarySeconds: Double?
    var costUSD: Double?
    var costPerAudioHourUSD: Double?
    var spentTotalUSD: Double?
    var state: String?
    var meetingsInIndex: Int?
    var searchHits: Int?
    var searchMeetings: Int?
    var steps: [StepReport] = []
    var error: String?
}
