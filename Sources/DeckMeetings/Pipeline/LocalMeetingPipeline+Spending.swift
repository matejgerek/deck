import DeckCore
import Foundation

extension LocalMeetingPipeline {
    func run(_ step: PipelineStep, of meeting: MeetingID) async -> Bool {
        await SpendContext.$meeting.withValue(meeting) {
            await perform(step, of: meeting)
        }
    }

    public func spending() async -> Spending {
        await ledger?.spending(now: Date(), calendar: .current) ?? Spending()
    }
}
