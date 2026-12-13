import DeckCore
import Foundation

extension LocalMeetingPipeline {
    func spent(on step: PipelineStep, of meeting: MeetingID) async -> Double {
        let cost = await ledger?.cost(of: meeting)
        return (step == .transcript ? cost?.transcriptUSD : cost?.summaryUSD) ?? 0
    }

    func spent(on step: PipelineStep, of meeting: MeetingID, since before: Double) async -> Double? {
        guard ledger != nil else { return nil }
        return max(0, await spent(on: step, of: meeting) - before)
    }
}
