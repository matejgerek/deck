import DeckCore
import Foundation

public struct PipelineTimeouts: Hashable, Sendable {
    public var transcriptBase: Double
    public var transcriptPerAudioSecond: Double
    public var summary: Double

    public init(transcriptBase: Double = 300, transcriptPerAudioSecond: Double = 1, summary: Double = 300) {
        self.transcriptBase = transcriptBase
        self.transcriptPerAudioSecond = transcriptPerAudioSecond
        self.summary = summary
    }

    func seconds(for step: PipelineStep, audioSeconds: Double) -> Double {
        switch step {
        case .transcript: transcriptBase + transcriptPerAudioSecond * audioSeconds
        case .summary: summary
        }
    }
}
