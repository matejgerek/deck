import DeckCalendar
import DeckCore
import DeckFixtures
import DeckThings
import Foundation

struct Composition {
    var todos: any TodoProvider
    var calendar: any CalendarProvider
    var now: @Sendable () -> Date
    var prepare: @Sendable () async -> Void

    static func make(options: LaunchOptions) -> Composition {
        if let scenario = options.fixtures {
            if BuildFlavor.isDevelopment {
                AppLog.app.notice("Using fixtures: \(scenario.rawValue, privacy: .public)")
                let world = FixtureWorld(scenario: scenario)
                let now = world.now
                return Composition(todos: world.todos, calendar: world.calendar, now: { now }, prepare: {})
            }
            AppLog.app.notice("Ignoring --fixtures in a release build")
        }
        if let unknown = options.unknownFixtures {
            AppLog.app.error("Unknown fixtures scenario \(unknown, privacy: .public)")
        }
        let calendar = EventKitCalendarProvider()
        return Composition(
            todos: ThingsTodoProvider(),
            calendar: calendar,
            now: { Date() },
            prepare: { _ = await calendar.requestAccess() }
        )
    }
}
