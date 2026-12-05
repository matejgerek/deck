import Foundation

actor SpendLedger {
    private let url: URL
    private let capUSD: Double

    init(url: URL, capUSD: Double) {
        self.url = url
        self.capUSD = capUSD
    }

    var totalUSD: Double { book().totalUSD }

    func outputTokensPerMinute() -> Double? {
        let entries = book().entries.filter { $0.audioSeconds > 0 && $0.outputTokens > 0 }
        let seconds = entries.map(\.audioSeconds).reduce(0, +)
        guard seconds > 0 else { return nil }
        return Double(entries.map(\.outputTokens).reduce(0, +)) / (seconds / 60)
    }

    func check(estimateUSD: Double) throws(MeetingsError) {
        let spent = book().totalUSD
        guard spent + estimateUSD <= capUSD else {
            throw .budgetExceeded(estimateUSD: estimateUSD, spentUSD: spent, capUSD: capUSD)
        }
    }

    func record(_ entry: SpendEntry) {
        var current = book()
        current.entries.append(entry)
        current.totalUSD += entry.costUSD
        current.capUSD = capUSD
        do {
            try JSONFiles.write(current, to: url)
        } catch {
            MeetingsLog.logger.error("Spend ledger not saved: \(error.reason, privacy: .public)")
        }
    }

    private func book() -> SpendBook {
        let stored = (try? JSONFiles.read(SpendBook.self, from: url)).flatMap { $0 }
        return stored ?? SpendBook(capUSD: capUSD, totalUSD: 0, entries: [])
    }
}
