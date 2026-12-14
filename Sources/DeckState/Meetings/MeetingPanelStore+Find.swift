import DeckCore
import Foundation

extension MeetingPanelStore {
    public var isFinding: Bool {
        detail != nil && focus.layer == .transcriptFind
    }

    public var visibleLines: [Int] {
        guard let lines = detail?.transcript?.lines else { return [] }
        guard let speakerFilter else { return Array(lines.indices) }
        return lines.indices.filter { lines[$0].speaker.name == speakerFilter }
    }

    public var findNeedle: String {
        findQuery.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // Summary points first, then transcript lines, so stepping walks the meeting top to bottom.
    public var findHits: [FindHit] {
        let needle = findNeedle
        guard isFinding, !needle.isEmpty, let detail else { return [] }
        let points = detail.summary?.points ?? []
        let lines = detail.transcript?.lines ?? []
        let summary = points.indices.filter { points[$0].localizedCaseInsensitiveContains(needle) }
        let transcript = visibleLines.filter { lines[$0].text.localizedCaseInsensitiveContains(needle) }
        return summary.map { FindHit(tab: .summary, index: $0) } + transcript.map { FindHit(tab: .transcript, index: $0) }
    }

    public var currentHit: FindHit? {
        let hits = findHits
        guard !hits.isEmpty else { return nil }
        return hits[min(findMatch, hits.count - 1)]
    }

    public var findMatches: [Int] {
        findHits.filter { $0.tab == tab }.map(\.index)
    }

    public var currentMatch: Int? {
        currentHit.flatMap { $0.tab == tab ? $0.index : nil }
    }

    public var canFind: Bool {
        (hasTranscript || hasSummary) && detail?.meeting.state == .ready
    }

    public func openFind() {
        guard canFind, focus.layer == .meeting else { return }
        focus.push(.transcriptFind)
    }

    public func nextMatch() {
        stepMatch(by: 1)
    }

    public func previousMatch() {
        stepMatch(by: -1)
    }

    public func closeFind() {
        guard focus.layers.contains(.transcriptFind) else { return }
        if let id = detail?.meeting.id, !findNeedle.isEmpty {
            activity.log(
                "meeting.searched",
                .attention,
                target: .meeting(id),
                p: ["where": "meeting", "hits": .int(findHits.count), "timed_out": false]
            )
        }
        focus.remove(.transcriptFind, cancelled: findNeedle.isEmpty)
        findQuery = ""
    }

    func findQueryChanged() {
        findMatch = findHits.firstIndex { $0.tab == tab } ?? 0
        followMatch()
    }

    private func stepMatch(by offset: Int) {
        let count = findHits.count
        guard count > 0 else { return }
        findMatch = (min(findMatch, count - 1) + offset + count) % count
        followMatch()
    }

    private func followMatch() {
        guard let hit = currentHit, hit.tab != tab else { return }
        show(hit.tab)
    }
}
