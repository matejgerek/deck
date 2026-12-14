import DeckCore
import Foundation

extension MeetingPanelStore {
    public var isFinding: Bool {
        detail != nil && focus.layer == .transcriptFind
    }

    public var visibleLines: [Int] {
        guard let lines = detail?.transcript?.lines else { return [] }
        if let cached = cachedVisibleLines, cached.version == transcriptVersion, cached.filter == speakerFilter {
            return cached.lines
        }
        let computed = speakerFilter.map { filter in
            lines.indices.filter { lines[$0].speaker.name == filter }
        } ?? Array(lines.indices)
        cachedVisibleLines = (transcriptVersion, speakerFilter, computed)
        return computed
    }

    public var findNeedle: String {
        findQuery.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public var findMatches: [Int] {
        let needle = findNeedle
        guard isFinding, !needle.isEmpty, let lines = detail?.transcript?.lines else { return [] }
        if let cached = cachedFindMatches,
           cached.version == transcriptVersion,
           cached.filter == speakerFilter,
           cached.needle == needle {
            return cached.matches
        }
        let matches = visibleLines.filter { lines[$0].text.localizedCaseInsensitiveContains(needle) }
        cachedFindMatches = (transcriptVersion, speakerFilter, needle, matches)
        return matches
    }

    public var currentMatch: Int? {
        let matches = findMatches
        guard !matches.isEmpty else { return nil }
        return matches[min(findMatch, matches.count - 1)]
    }

    public var canFind: Bool {
        hasTranscript && detail?.meeting.state == .ready
    }

    public func openFind() {
        guard canFind, focus.layer == .meeting else { return }
        show(.transcript)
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
                p: ["where": "transcript", "hits": .int(findMatches.count), "timed_out": false]
            )
        }
        focus.remove(.transcriptFind, cancelled: findNeedle.isEmpty)
        findQuery = ""
    }

    private func stepMatch(by offset: Int) {
        let count = findMatches.count
        guard count > 0 else { return }
        findMatch = (min(findMatch, count - 1) + offset + count) % count
    }
}
