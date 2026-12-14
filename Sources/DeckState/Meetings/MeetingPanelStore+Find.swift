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

    public var findMatches: [Int] {
        let needle = findNeedle
        guard isFinding, !needle.isEmpty, let lines = detail?.transcript?.lines else { return [] }
        return visibleLines.filter { lines[$0].text.localizedCaseInsensitiveContains(needle) }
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
