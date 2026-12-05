import DeckCore
import Foundation

@MainActor
public final class RecordingTriggers {
    private let schedule: ScheduleStore
    private let recording: RecordingStore
    private let present: @MainActor () -> Void
    private let window: TimeInterval
    private let interval: Duration
    private let now: @Sendable () -> Date
    private var prompted: Set<EventID> = []
    private var loop: Task<Void, Never>?

    public init(
        schedule: ScheduleStore,
        recording: RecordingStore,
        present: @escaping @MainActor () -> Void,
        window: Duration = .seconds(5 * 60),
        interval: Duration = .seconds(15),
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.schedule = schedule
        self.recording = recording
        self.present = present
        self.window = TimeInterval(window.components.seconds)
        self.interval = interval
        self.now = now
    }

    public func start() {
        guard loop == nil else { return }
        let interval = interval
        loop = Task { [weak self] in
            while !Task.isCancelled {
                self?.check()
                try? await Task.sleep(for: interval)
            }
        }
    }

    func check() {
        guard case .idle = recording.phase else { return }
        let moment = now()
        let entries = schedule.agenda?.entries ?? []
        let starting = entries.first { entry in
            let event = entry.event
            return event.isMeeting && !entry.isDeclined && !event.isAllDay && !prompted.contains(event.id)
                && event.start <= moment && moment.timeIntervalSince(event.start) < window && event.end > moment
        }
        guard let event = starting?.event else { return }
        prompted.insert(event.id)
        recording.prompt(for: event)
        present()
    }
}
