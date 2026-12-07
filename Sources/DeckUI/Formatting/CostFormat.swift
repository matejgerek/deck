import DeckCore
import Foundation

enum CostFormat {
    static let note = "Transcripts are priced from Gemini's token counts. Summaries show what Claude Code reports at API prices; "
        + "on a Claude subscription they aren't billed separately."

    static func amount(_ usd: Double, locale: Locale = .current) -> String {
        let style = FloatingPointFormatStyle<Double>.Currency(code: "USD", locale: locale).precision(.fractionLength(2))
        guard usd > 0, usd < 0.005 else { return max(0, usd).formatted(style) }
        return "<" + 0.01.formatted(style)
    }

    static func meeting(_ cost: CostBreakdown, locale: Locale = .current) -> String? {
        switch (cost.transcriptUSD, cost.summaryUSD) {
        case let (transcript?, summary?):
            "Cost \(amount(cost.totalUSD, locale: locale)) · transcript \(amount(transcript, locale: locale))"
                + " · summary \(amount(summary, locale: locale))"
        case let (transcript?, nil): "Transcript cost \(amount(transcript, locale: locale))"
        case let (nil, summary?): "Summary cost \(amount(summary, locale: locale))"
        case (nil, nil): nil
        }
    }

    static func split(_ cost: CostBreakdown, locale: Locale = .current) -> String {
        "Transcripts \(amount(cost.transcriptUSD ?? 0, locale: locale)) · summaries \(amount(cost.summaryUSD ?? 0, locale: locale))"
    }
}
