import DeckCore
import Foundation

actor SpendLedger {
    private let url: URL
    private let capUSD: Double?
    private var loaded: SpendBook?

    init(url: URL, capUSD: Double? = nil) {
        self.url = url
        self.capUSD = capUSD
    }

    var totalUSD: Double { book().totalUSD }

    func entries() -> [SpendEntry] {
        book().entries
    }

    func cost(of meeting: MeetingID) -> CostBreakdown? {
        SpendTally.cost(of: meeting, in: book().entries)
    }

    func spending(now: Date, calendar: Calendar) -> Spending {
        SpendTally.spending(book().entries, now: now, calendar: calendar)
    }

    func outputTokensPerMinute() -> Double? {
        let entries = book().entries.filter { $0.audioSeconds > 0 && $0.outputTokens > 0 }
        let seconds = entries.map(\.audioSeconds).reduce(0, +)
        guard seconds > 0 else { return nil }
        return Double(entries.map(\.outputTokens).reduce(0, +)) / (seconds / 60)
    }

    func check(estimateUSD: Double) throws(MeetingsError) {
        guard let capUSD else { return }
        let spent = book().totalUSD
        guard spent + estimateUSD <= capUSD else {
            throw .budgetExceeded(estimateUSD: estimateUSD, spentUSD: spent, capUSD: capUSD)
        }
    }

    func record(_ entry: SpendEntry) {
        var current = book()
        current.entries.append(entry)
        current.totalUSD = current.entries.map(\.costUSD).reduce(0, +)
        current.capUSD = capUSD
        loaded = current
        do {
            try JSONFiles.write(current, to: url)
        } catch {
            MeetingsLog.logger.error("Spend ledger not saved: \(error.reason, privacy: .public)")
        }
    }

    private func book() -> SpendBook {
        if let loaded { return loaded }
        let book: SpendBook
        do {
            book = try JSONFiles.read(SpendBook.self, from: url) ?? SpendBook(capUSD: capUSD, totalUSD: 0, entries: [])
        } catch {
            MeetingsLog.logger.error("Spend ledger unreadable, starting a new one: \(error.reason, privacy: .public)")
            setAside()
            book = SpendBook(capUSD: capUSD, totalUSD: 0, entries: [])
        }
        loaded = book
        return book
    }

    private func setAside() {
        let stamp = Int(Date().timeIntervalSince1970)
        let name = "\(url.deletingPathExtension().lastPathComponent)-unreadable-\(stamp).\(url.pathExtension)"
        do {
            try FileManager.default.moveItem(at: url, to: url.deletingLastPathComponent().appending(path: name))
        } catch {
            MeetingsLog.logger.error("Unreadable spend ledger not moved aside: \(error.localizedDescription, privacy: .public)")
        }
    }
}
