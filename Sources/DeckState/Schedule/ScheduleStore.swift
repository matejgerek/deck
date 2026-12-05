import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class ScheduleStore {
    public private(set) var state: CardState<ScheduleDay> = .empty(reason: "Nothing scheduled today")

    private let provider: any CalendarProvider
    private let calendar: Calendar
    private let now: @Sendable () -> Date
    private let timeout: Duration
    @ObservationIgnored private var watch: Task<Void, Never>?

    public init(
        provider: any CalendarProvider,
        calendar: Calendar = .current,
        timeout: Duration = .seconds(5),
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.provider = provider
        self.calendar = calendar
        self.timeout = timeout
        self.now = now
    }

    public func start() {
        guard watch == nil else { return }
        let changes = provider.changes
        watch = Task { [weak self] in
            await self?.refresh()
            for await _ in changes {
                await self?.refresh()
            }
        }
    }

    public func refresh() async {
        let provider = provider
        let moment = now()
        let start = calendar.startOfDay(for: moment)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        let day = DateInterval(start: start, end: end)
        let health = await provider.health
        let result: Result<ScheduleDay, any Error>
        do {
            result = .success(try await Deadline.run(within: timeout) {
                async let events = provider.events(in: day)
                async let calendars = provider.calendars()
                let byID = Dictionary(try await calendars.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
                return ScheduleDay(events: try await events, calendars: byID, now: moment)
            })
        } catch {
            result = .failure(error)
        }
        state = CardResolver.resolve(
            health: health,
            result: result,
            previous: state,
            isEmpty: { $0.events.isEmpty },
            emptyReason: "Nothing scheduled today"
        )
    }
}
