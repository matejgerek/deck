import DeckCore
import Foundation

public actor ActivityLog: ActivityRecorder, ActivityReader {
    public static let capacity = 500
    private static let flushInterval = Duration.seconds(1)
    private static let flushThreshold = 64 * 1024
    private static let pendingLimit = 1024 * 1024
    private static let diskDays = 2

    private let continuation: AsyncStream<ActivityLogItem>.Continuation
    private let encoder = JSONEncoder()
    private var writer: ActivityFileWriter?
    private var buffer: [ActivityEvent] = []
    private var pending = Data()
    private var pendingDay: Day?
    private var flushTimer: Task<Void, Never>?

    public init(folder: URL?) {
        writer = folder.map(ActivityFileWriter.init(folder:))
        let (stream, continuation) = AsyncStream.makeStream(of: ActivityLogItem.self, bufferingPolicy: .unbounded)
        self.continuation = continuation
        Task { await self.drain(stream) }
    }

    public nonisolated func record(_ event: ActivityEvent) {
        continuation.yield(.event(event))
    }

    public func flush() async {
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            continuation.yield(.sync(toDisk: true) { done.resume() })
        }
    }

    // Blocks the calling thread, so call it only off the cooperative pool (applicationWillTerminate on main).
    // The drain runs on the pool, never on main, so waiting here cannot deadlock it.
    @discardableResult
    public nonisolated func flushBlocking(timeout: TimeInterval) -> Bool {
        let semaphore = DispatchSemaphore(value: 0)
        continuation.yield(.sync(toDisk: true) { semaphore.signal() })
        return semaphore.wait(timeout: .now() + timeout) == .success
    }

    public func recent(since: Date, about target: ActivityTarget?) async -> [ActivityEvent] {
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            continuation.yield(.sync(toDisk: false) { done.resume() })
        }
        var events = buffer
        let oldest = buffer.lazy.map(\.time).min()
        if writer != nil, oldest.map({ since < $0 }) ?? true {
            writePending()
            events += diskEvents(since: since, excluding: buffer)
        }
        return events
            .filter { $0.time >= since && (target == nil || $0.target == target) }
            .sorted { ($0.time, $0.sequence) < ($1.time, $1.sequence) }
    }

    private func drain(_ stream: AsyncStream<ActivityLogItem>) async {
        for await item in stream {
            switch item {
            case let .event(event):
                accept(event)
            case let .sync(toDisk, done):
                if toDisk { writePending() }
                done()
            }
        }
    }

    private func accept(_ event: ActivityEvent) {
        buffer.append(event)
        if buffer.count > Self.capacity {
            buffer.removeFirst(buffer.count - Self.capacity)
        }
        guard writer != nil else { return }
        if pendingDay != event.day {
            writePending()
            pendingDay = event.day
        }
        do {
            pending.append(try encoder.encode(event))
            pending.append(UInt8(ascii: "\n"))
        } catch {
            ActivityOSLog.logger.error("Cannot encode \(event.name, privacy: .public): \(error, privacy: .public)")
        }
        if pending.count >= Self.flushThreshold {
            writePending()
        } else if flushTimer == nil {
            flushTimer = Task { [weak self] in
                try? await Task.sleep(for: Self.flushInterval)
                await self?.timerFired()
            }
        }
    }

    private func timerFired() {
        flushTimer = nil
        writePending()
    }

    private func writePending() {
        guard let day = pendingDay, !pending.isEmpty, var current = writer else { return }
        defer { writer = current }
        do {
            try current.append(pending, day: day)
            pending.removeAll(keepingCapacity: true)
        } catch {
            guard pending.count >= Self.pendingLimit else {
                ActivityOSLog.logger.error("Will retry \(self.pending.count) bytes of activity: \(error, privacy: .public)")
                return
            }
            ActivityOSLog.logger.error("Dropped \(self.pending.count) bytes of activity: \(error, privacy: .public)")
            pending.removeAll()
        }
    }

    private func diskEvents(since: Date, excluding known: [ActivityEvent]) -> [ActivityEvent] {
        guard let folder = writer?.folder else { return [] }
        let today = Day(Date())
        let firstAllowed = today.adding(days: 1 - Self.diskDays) ?? today
        var day = max(Day(since), firstAllowed)
        var files: [URL] = []
        while day <= today {
            files.append(ActivityFolder.fileURL(for: day, in: folder))
            guard let next = day.adding(days: 1) else { break }
            day = next
        }
        let knownTimes = Dictionary(grouping: known.map { ($0.sequence, $0.time) }, by: \.0).mapValues { $0.map(\.1) }
        return files.flatMap(ActivityFileReader.events(in:)).filter { event in
            event.time >= since
                && !(knownTimes[event.sequence] ?? []).contains { abs($0.timeIntervalSince(event.time)) < 0.002 }
        }
    }
}
