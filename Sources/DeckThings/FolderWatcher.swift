import CoreServices
import Foundation

final class FolderWatcher: @unchecked Sendable {
    private let onChange: @Sendable () -> Void
    private let debounce: TimeInterval
    private let queue = DispatchQueue(label: "com.matejgerek.deck.things.watch")
    private var stream: FSEventStreamRef?
    private var pending: DispatchWorkItem?

    init?(folder: URL, latency: TimeInterval, debounce: TimeInterval, onChange: @escaping @Sendable () -> Void) {
        self.onChange = onChange
        self.debounce = debounce
        var context = FSEventStreamContext(
            version: 0,
            info: Unmanaged.passUnretained(self).toOpaque(),
            retain: nil,
            release: nil,
            copyDescription: nil
        )
        let callback: FSEventStreamCallback = { _, info, _, paths, _, _ in
            guard let info else { return }
            let changed = unsafeBitCast(paths, to: NSArray.self).compactMap { $0 as? String }
            Unmanaged<FolderWatcher>.fromOpaque(info).takeUnretainedValue().received(changed)
        }
        guard let stream = FSEventStreamCreate(
            nil,
            callback,
            &context,
            [folder.path(percentEncoded: false)] as CFArray,
            FSEventStreamEventId(kFSEventStreamEventIdSinceNow),
            latency,
            FSEventStreamCreateFlags(kFSEventStreamCreateFlagFileEvents | kFSEventStreamCreateFlagUseCFTypes)
        ) else { return nil }
        self.stream = stream
        FSEventStreamSetDispatchQueue(stream, queue)
        FSEventStreamStart(stream)
    }

    deinit {
        pending?.cancel()
        guard let stream else { return }
        FSEventStreamStop(stream)
        FSEventStreamInvalidate(stream)
        FSEventStreamRelease(stream)
    }

    private func received(_ paths: [String]) {
        guard paths.contains(where: { $0.hasSuffix("main.sqlite") || $0.hasSuffix("main.sqlite-wal") }) else { return }
        pending?.cancel()
        let work = DispatchWorkItem { [onChange] in onChange() }
        pending = work
        queue.asyncAfter(deadline: .now() + debounce, execute: work)
    }
}
