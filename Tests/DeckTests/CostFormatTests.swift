import DeckCore
@testable import DeckUI
import Foundation
import Testing

struct CostFormatTests {
    private let locale = Locale(identifier: "en_US")

    @Test func formatsAmountsInCents() {
        #expect(CostFormat.amount(0.07, locale: locale) == "$0.07")
        #expect(CostFormat.amount(1.5, locale: locale) == "$1.50")
        #expect(CostFormat.amount(1_234.5, locale: locale) == "$1,234.50")
        #expect(CostFormat.amount(0, locale: locale) == "$0.00")
    }

    @Test func showsTinyAmountsAsLessThanACent() {
        #expect(CostFormat.amount(0.0004, locale: locale) == "<$0.01")
        #expect(CostFormat.amount(0.0049, locale: locale) == "<$0.01")
        #expect(CostFormat.amount(0.006, locale: locale) == "$0.01")
    }

    @Test func describesAMeetingsCost() {
        let both = CostBreakdown(transcriptUSD: 0.06, summaryUSD: 0.01)
        #expect(CostFormat.meeting(both, locale: locale) == "Cost $0.07 · transcript $0.06 · summary $0.01")
        #expect(CostFormat.meeting(CostBreakdown(transcriptUSD: 0.06), locale: locale) == "Transcript cost $0.06")
        #expect(CostFormat.meeting(CostBreakdown(summaryUSD: 0.002), locale: locale) == "Summary cost <$0.01")
        #expect(CostFormat.meeting(CostBreakdown(), locale: locale) == nil)
    }

    @Test func splitsTotals() {
        let cost = CostBreakdown(transcriptUSD: 1.2)
        #expect(CostFormat.split(cost, locale: locale) == "Transcripts $1.20 · summaries $0.00")
    }
}
