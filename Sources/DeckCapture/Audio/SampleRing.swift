import Foundation
import Synchronization

final class SampleRing: @unchecked Sendable {
    let sampleRate: Double
    private let capacity: Int
    private let mask: Int
    private let storage: UnsafeMutablePointer<Float>
    private let writeIndex = Atomic<Int>(0)
    private let readIndex = Atomic<Int>(0)
    private let dropped = Atomic<Int>(0)

    init(sampleRate: Double, minimumSeconds: Double = 10) {
        var size = 1
        while Double(size) < sampleRate * minimumSeconds { size <<= 1 }
        self.sampleRate = sampleRate
        capacity = size
        mask = size - 1
        storage = .allocate(capacity: size)
        storage.initialize(repeating: 0, count: size)
    }

    deinit { storage.deallocate() }

    var droppedFrames: Int { dropped.load(ordering: .relaxed) }

    var deliveredFrames: Int { writeIndex.load(ordering: .relaxed) + dropped.load(ordering: .relaxed) }

    func write(interleaved samples: UnsafePointer<Float>, frames: Int, channels: Int) {
        guard frames > 0, channels > 0 else { return }
        let write = writeIndex.load(ordering: .relaxed)
        let read = readIndex.load(ordering: .acquiring)
        let count = min(frames, capacity - (write - read))
        if count < frames { dropped.wrappingAdd(frames - count, ordering: .relaxed) }
        guard count > 0 else { return }
        if channels == 1 {
            let start = write & mask
            let first = min(count, capacity - start)
            (storage + start).update(from: samples, count: first)
            if first < count { storage.update(from: samples + first, count: count - first) }
        } else if channels == 2 {
            for frame in 0..<count {
                let base = frame * 2
                storage[(write + frame) & mask] = (samples[base] + samples[base + 1]) * 0.5
            }
        } else {
            let scale = 1 / Float(channels)
            for frame in 0..<count {
                var sum: Float = 0
                let base = frame * channels
                for channel in 0..<channels { sum += samples[base + channel] }
                storage[(write + frame) & mask] = sum * scale
            }
        }
        writeIndex.store(write + count, ordering: .releasing)
    }

    func read(into destination: UnsafeMutablePointer<Float>, maxFrames: Int) -> Int {
        let read = readIndex.load(ordering: .relaxed)
        let write = writeIndex.load(ordering: .acquiring)
        let count = min(maxFrames, write - read)
        guard count > 0 else { return 0 }
        let start = read & mask
        let first = min(count, capacity - start)
        destination.update(from: storage + start, count: first)
        if first < count { (destination + first).update(from: storage, count: count - first) }
        readIndex.store(read + count, ordering: .releasing)
        return count
    }
}
