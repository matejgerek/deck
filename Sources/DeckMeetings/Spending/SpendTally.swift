import DeckCore
import Foundation

enum SpendTally {
    static func cost(of meeting: MeetingID, in entries: [SpendEntry]) -> CostBreakdown? {
        breakdown(entries.filter { $0.meeting == meeting })
    }

    static func spending(_ entries: [SpendEntry], now: Date, calendar: Calendar) -> Spending {
        let month = entries.filter { calendar.isDate($0.date, equalTo: now, toGranularity: .month) }
        return Spending(thisMonth: breakdown(month), allTime: breakdown(entries))
    }

    static func breakdown(_ entries: [SpendEntry]) -> CostBreakdown? {
        guard !entries.isEmpty else { return nil }
        let summary = entries.filter { $0.step == .summary }
        let transcript = entries.filter { $0.step != .summary }
        return CostBreakdown(
            transcriptUSD: transcript.isEmpty ? nil : transcript.map(\.costUSD).reduce(0, +),
            summaryUSD: summary.isEmpty ? nil : summary.map(\.costUSD).reduce(0, +)
        )
    }
}
