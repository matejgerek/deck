import DeckCore
@testable import DeckMeetings
import Foundation
import Testing

struct SpendLedgerTests {
    private let folder = FileManager.default.temporaryDirectory
        .appending(path: "DeckTests-\(UUID().uuidString)", directoryHint: .isDirectory)

    private var url: URL { folder.appending(path: "spend.json") }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Prague") ?? .gmt
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)) ?? Date()
    }

    private func entry(
        _ meeting: String?,
        _ step: PipelineStep,
        cost: Double,
        at date: Date = Date(),
        audioSeconds: Double = 0,
        outputTokens: Int = 0
    ) -> SpendEntry {
        SpendEntry(
            date: date,
            key: "piece",
            model: step == .transcript ? "gemini" : "claude",
            audioSeconds: audioSeconds,
            costUSD: cost,
            inputTokens: 0,
            outputTokens: outputTokens,
            meeting: meeting.map { MeetingID($0) },
            step: step,
            provider: step == .transcript ? .gemini : .claude,
            basis: step == .transcript ? .pricedFromTokens : .reportedAPIEquivalent
        )
    }

    @Test func keepsEntriesAcrossLaunches() async throws {
        let first = SpendLedger(url: url)
        await first.record(entry("m1", .transcript, cost: 0.04))
        await first.record(entry("m1", .transcript, cost: 0.02))
        let reopened = SpendLedger(url: url)
        #expect(await reopened.entries().count == 2)
        #expect(abs(await reopened.totalUSD - 0.06) < 1e-9)
        let book = try #require(try JSONFiles.read(SpendBook.self, from: url))
        #expect(book.capUSD == nil)
        #expect(book.entries.first?.meeting == MeetingID("m1"))
    }

    @Test func splitsAMeetingIntoTranscriptAndSummary() async {
        let ledger = SpendLedger(url: url)
        await ledger.record(entry("m1", .transcript, cost: 0.03))
        await ledger.record(entry("m1", .transcript, cost: 0.03))
        await ledger.record(entry("m1", .summary, cost: 0.01))
        await ledger.record(entry("m2", .transcript, cost: 0.5))
        let cost = await ledger.cost(of: MeetingID("m1"))
        #expect(abs((cost?.transcriptUSD ?? 0) - 0.06) < 1e-9)
        #expect(abs((cost?.summaryUSD ?? 0) - 0.01) < 1e-9)
        #expect(abs((cost?.totalUSD ?? 0) - 0.07) < 1e-9)
        #expect(await ledger.cost(of: MeetingID("m2"))?.summaryUSD == nil)
    }

    @Test func meetingsWithoutEntriesHaveNoCost() async {
        let ledger = SpendLedger(url: url)
        await ledger.record(entry("m1", .transcript, cost: 0.03))
        #expect(await ledger.cost(of: MeetingID("older")) == nil)
    }

    @Test func countsThisMonthInTheLocalCalendar() async {
        let ledger = SpendLedger(url: url)
        await ledger.record(entry("m1", .transcript, cost: 1, at: date(2026, 11, 30, 23, 30)))
        await ledger.record(entry("m2", .transcript, cost: 2, at: date(2026, 12, 1, 0, 10)))
        await ledger.record(entry("m2", .summary, cost: 0.5, at: date(2026, 12, 31, 23, 59)))
        await ledger.record(entry(nil, .transcript, cost: 4, at: date(2025, 12, 15, 12)))
        let spending = await ledger.spending(now: date(2026, 12, 7, 9), calendar: calendar)
        #expect(spending.thisMonth == CostBreakdown(transcriptUSD: 2, summaryUSD: 0.5))
        #expect(spending.allTime == CostBreakdown(transcriptUSD: 7, summaryUSD: 0.5))
        let january = await ledger.spending(now: date(2027, 1, 1, 0, 0), calendar: calendar)
        #expect(january.thisMonth == nil)
        #expect(january.allTime?.totalUSD == 7.5)
    }

    @Test func emptyLedgerHasNoSpending() async {
        let spending = await SpendLedger(url: url).spending(now: Date(), calendar: calendar)
        #expect(spending == Spending())
    }

    @Test func withoutACapNothingIsRefused() async throws {
        let ledger = SpendLedger(url: url)
        await ledger.record(entry("m1", .transcript, cost: 1_000))
        try await ledger.check(estimateUSD: 1_000)
    }

    @Test func aCapStillRefusesOverBudgetRequests() async {
        let ledger = SpendLedger(url: url, capUSD: 1)
        await ledger.record(entry("m1", .transcript, cost: 0.9))
        await #expect(throws: MeetingsError.self) { try await ledger.check(estimateUSD: 0.2) }
    }

    @Test func unreadableFileIsSetAsideAndRecordingContinues() async throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("{ not json".utf8).write(to: url)
        let ledger = SpendLedger(url: url)
        #expect(await ledger.entries().isEmpty)
        await ledger.record(entry("m1", .transcript, cost: 0.02))
        #expect(await SpendLedger(url: url).entries().count == 1)
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false))
        #expect(names.contains { $0.hasPrefix("spend-unreadable-") })
    }

    @Test func readsLedgersWrittenBeforeCostsWereTagged() async throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let legacy = """
        {"capUSD":1,"totalUSD":0.05,"entries":[{"audioSeconds":600,"costUSD":0.05,"date":"2026-11-02T10:00:00Z",
        "estimateUSD":0.06,"inputTokens":19200,"key":"abc","model":"gemini-3.5-transcribe","outputTokens":3000}]}
        """
        try Data(legacy.utf8).write(to: url)
        let ledger = SpendLedger(url: url)
        #expect(await ledger.entries().count == 1)
        #expect(await ledger.outputTokensPerMinute() == 300)
        let spending = await ledger.spending(now: date(2026, 11, 20, 12), calendar: calendar)
        #expect(spending.thisMonth == CostBreakdown(transcriptUSD: 0.05))
    }

    @Test func summariesDoNotSkewTheTranscriptEstimate() async {
        let ledger = SpendLedger(url: url)
        await ledger.record(entry("m1", .transcript, cost: 0.05, audioSeconds: 60, outputTokens: 500))
        await ledger.record(entry("m1", .summary, cost: 0.01, outputTokens: 4_000))
        #expect(await ledger.outputTokensPerMinute() == 500)
    }
}
