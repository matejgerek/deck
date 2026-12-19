import DeckCore
import EventKit
import Foundation

final class ChangeFeed: @unchecked Sendable {
    private let lock = NSLock()
    private let broadcaster = Broadcaster<Void>()
    private let delay: Duration
    private var pending: Task<Void, Never>?
    private var authorizationWatch: Task<Void, Never>?

    init(delay: Duration) {
        self.delay = delay
    }

    deinit {
        pending?.cancel()
        authorizationWatch?.cancel()
    }

    func stream() -> AsyncStream<Void> {
        broadcaster.stream()
    }

    func signal() {
        let broadcaster = broadcaster
        let delay = delay
        lock.withLock {
            pending?.cancel()
            pending = Task {
                try? await Task.sleep(for: delay)
                guard !Task.isCancelled else { return }
                broadcaster.send(())
            }
        }
    }

    func watchAuthorization(every interval: Duration) {
        lock.withLock {
            guard authorizationWatch == nil else { return }
            authorizationWatch = Task { [weak self] in
                var last = EKEventStore.authorizationStatus(for: .event)
                while !Task.isCancelled {
                    try? await Task.sleep(for: last == .fullAccess ? interval * 15 : interval)
                    let status = EKEventStore.authorizationStatus(for: .event)
                    if status != last {
                        last = status
                        self?.signal()
                    }
                }
            }
        }
    }
}
