import Foundation

struct AudioLayout: Hashable, Sendable {
    var entries: [AudioEntry]

    var duration: Double { entries.map(\.end).max() ?? 0 }

    var hasSeparateMic: Bool {
        entries.contains { $0.channels.contains(.mic) } && entries.contains { $0.channels.contains(.system) }
    }

    func limited(to seconds: Double?) -> AudioLayout {
        guard let seconds else { return self }
        return AudioLayout(entries: entries.compactMap { entry in
            guard entry.start < seconds else { return nil }
            var trimmed = entry
            trimmed.duration = min(entry.duration, seconds - entry.start)
            return trimmed
        })
    }
}
