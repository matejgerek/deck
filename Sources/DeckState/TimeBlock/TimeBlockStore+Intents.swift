import DeckCore
import Foundation

extension TimeBlockStore {
    @discardableResult
    public func block(_ todo: TodoID, at start: Date, minutes: Int, title: String? = nil) -> IntentOutcome {
        guard minutes > 0 else { return .refused("A time block needs a length in minutes") }
        let item = today.currentList?.item(todo)
        guard let name = title ?? item?.todo.title else {
            return .refused("That to-do isn't in Open work here; give its title to block time for it")
        }
        if item?.isDone == true { return .refused("It's already done: \(name)") }
        guard let target = target(among: schedule.knownCalendars) else {
            return .refused("No calendar Deck can add events to; pick one in Settings")
        }
        var properties: [String: ActivityValue] = ["via": "explicit"]
        if let estimate = item?.estimateMinutes { properties["fits_estimate"] = .bool(minutes >= estimate) }
        let line = place(todo, title: name, at: start, minutes: minutes, on: target, properties: properties)
        return .ok("\(line): \(name)")
    }

    @discardableResult
    func place(
        _ todo: TodoID,
        title: String,
        at start: Date,
        minutes: Int,
        on calendar: CalendarInfo,
        properties: [String: ActivityValue]
    ) -> String {
        let end = start.addingTimeInterval(TimeInterval(minutes * 60))
        let line = "Blocked \(ClockText.range(from: start, to: end)) on your \(calendar.title) calendar"
        var properties = properties
        properties["minutes"] = .int(minutes)
        properties["lead_min"] = .int(Int(start.timeIntervalSince(schedule.now) / 60))
        properties["preferred_calendar"] = .bool(calendar.id == preferredCalendar())
        let activity = activity
        let started = activity.now()
        schedule.create(
            EventDraft(title: title, start: start, end: end, calendar: calendar.id),
            doneText: line,
            failureText: "Couldn't block it on your calendar",
            event: "timeblock.created"
        ) { result in
            var settled = properties
            switch result {
            case let .success(event):
                settled["event_id"] = .string(event.rawValue)
            case let .failure(error):
                settled["error"] = .string(ActivityError.code(error))
            }
            activity.log(
                "timeblock.created",
                target: .todo(todo),
                outcome: (try? result.get()) == nil ? .failed : .ok,
                ms: activity.milliseconds(since: started),
                label: title,
                p: settled
            )
        }
        return line
    }

    func refuse(_ reason: String) {
        activity.log("timeblock.refused", target: today.selection.map(ActivityTarget.todo), p: ["reason": .string(reason)])
    }
}
