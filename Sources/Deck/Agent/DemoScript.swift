import DeckCore
import DeckState
import Foundation

@MainActor
final class DemoScript {
    weak var agent: AgentStore?
    private let today: TodayStore
    private let activity: ActivityTracker
    private let variant: DemoVariant

    init(today: TodayStore, activity: ActivityTracker, variant: DemoVariant) {
        self.today = today
        self.activity = activity
        self.variant = variant
    }

    func perform(_ request: AgentRequest) async throws(AgentRunError) -> AgentReply {
        let run = request.run
        try await pause(.milliseconds(1_200))
        switch variant {
        case .missing:
            return AgentReply(text: "No to-do about “insurance” in Today.", costUSD: 0.004, turns: 2)
        case .stuck:
            try await add("Send revised quote to Kovac", in: run)
            try await pause(.milliseconds(600))
            throw .timedOut
        case .full:
            try await add("Send revised quote to Kovac", in: run)
            try await add("Confirm January pallet volumes", in: run)
            try await moveToFriday(in: run)
            try await pause(.milliseconds(400))
            return AgentReply(text: "Added 2 to-dos, moved 1 to Friday.", costUSD: 0.014, duration: .seconds(5), turns: 4)
        }
    }

    private func add(_ title: String, in run: AgentRunID) async throws(AgentRunError) {
        let action = "Adding to-do \(title)"
        agent?.toolBegan(run: run, action: action, target: nil)
        try await pause(.milliseconds(500))
        let created = ActivityOrigin.$current.withValue(.agent(run: run)) { today.create(TodoDraft(title: title)) }
        if let id = created.id {
            activity.remember(title, for: .todo(id))
            agent?.toolBegan(run: run, action: action, target: .todo(id))
        }
        try await pause(.milliseconds(700))
        agent?.toolEnded(run: run)
    }

    private func moveToFriday(in run: AgentRunID) async throws(AgentRunError) {
        guard let list = today.currentList,
              let item = list.today.first(where: { $0.todo.title == "Send November invoice" }) ?? list.today.last,
              let friday = Self.nextFriday(after: list.day)
        else { return }
        activity.remember(item.todo.title, for: .todo(item.id))
        agent?.toolBegan(run: run, action: "Moving \(item.todo.title) to Fri", target: .todo(item.id))
        try await pause(.milliseconds(900))
        ActivityOrigin.$current.withValue(.agent(run: run)) { _ = today.schedule(item.id, to: .date(friday)) }
        agent?.toolEnded(run: run)
    }

    private func pause(_ duration: Duration) async throws(AgentRunError) {
        do {
            try await Task.sleep(for: duration * Self.pace)
        } catch {
            throw .cancelled
        }
    }

    private static let pace = ProcessInfo.processInfo.environment["DECK_AGENT_DEMO_PACE"].flatMap(Double.init) ?? 1

    private static func nextFriday(after day: Day) -> Day? {
        guard let start = day.start() else { return nil }
        let weekday = Calendar.current.component(.weekday, from: start)
        let ahead = (6 - weekday + 7) % 7
        return day.adding(days: ahead == 0 ? 7 : ahead)
    }
}
