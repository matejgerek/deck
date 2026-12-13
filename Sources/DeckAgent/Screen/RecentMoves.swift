import DeckCore
import Foundation
import Synchronization

public final class RecentMoves: ActivityRecorder, ActivityReader {
    private static let kept = 300

    private let log: any ActivityRecorder & ActivityReader
    private let events = Mutex<[ActivityEvent]>([])

    public init(log: any ActivityRecorder & ActivityReader) {
        self.log = log
    }

    public func record(_ event: ActivityEvent) {
        events.withLock { events in
            events.append(event)
            if events.count > Self.kept { events.removeFirst(events.count - Self.kept) }
        }
        log.record(event)
    }

    public func recent(since: Date, about target: ActivityTarget?) async -> [ActivityEvent] {
        let logged = await log.recent(since: since, about: target)
        guard logged.isEmpty else { return logged }
        return latest(since: since).filter { target == nil || $0.target == target }
    }

    func latest(since: Date) -> [ActivityEvent] {
        events.withLock { events in events.filter { $0.time >= since } }
    }
}
