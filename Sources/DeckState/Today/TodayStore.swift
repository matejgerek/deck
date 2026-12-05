import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class TodayStore {
    public private(set) var state: CardState<TodaySnapshot> = .empty(reason: "Nothing in Today")

    private let provider: any TodoProvider
    private let timeout: Duration
    @ObservationIgnored private var watch: Task<Void, Never>?

    public init(provider: any TodoProvider, timeout: Duration = .seconds(5)) {
        self.provider = provider
        self.timeout = timeout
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
        let health = await provider.health
        let result: Result<TodaySnapshot, any Error>
        do {
            result = .success(try await Deadline.run(within: timeout) { try await provider.today() })
        } catch {
            result = .failure(error)
        }
        state = CardResolver.resolve(
            health: health,
            result: result,
            previous: state,
            isEmpty: { $0.todos.isEmpty },
            emptyReason: "Nothing in Today"
        )
    }
}
