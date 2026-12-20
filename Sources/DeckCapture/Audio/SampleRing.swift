import Foundation
import Synchronization

final class SampleRing: @unchecked Sendable {
    private static let silenceFloor: Float = 0.001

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
        write(frames: frames, channels: channels, scale: 1 / Float(channels)) { frame, channel in
            samples[frame * channels + channel]
        }
    }

    // Silent inputs of an interface stay out of the mix, so one mic among many keeps its full level.
    func write(planar samples: UnsafePointer<UnsafeMutablePointer<Float>>, frames: Int, channels: Int) {
        var active: UInt64 = 0
        for channel in 0..<min(channels, UInt64.bitWidth) where Self.isAudible(samples[channel], frames: frames) {
            active |= 1 << UInt64(channel)
        }
        guard active != 0 else {
            write(frames: frames, channels: channels, scale: 1 / Float(channels)) { frame, channel in samples[channel][frame] }
            return
        }
        write(frames: frames, channels: channels, scale: 1 / Float(active.nonzeroBitCount)) { frame, channel in
            active & (1 << UInt64(channel)) == 0 ? 0 : samples[channel][frame]
        }
    }

    private static func isAudible(_ channel: UnsafeMutablePointer<Float>, frames: Int) -> Bool {
        for frame in 0..<frames where abs(channel[frame]) > silenceFloor { return true }
        return false
    }

    @inline(__always)
    private func write(frames: Int, channels: Int, scale: Float, sample: (_ frame: Int, _ channel: Int) -> Float) {
        guard frames > 0, channels > 0 else { return }
        let write = writeIndex.load(ordering: .relaxed)
        let read = readIndex.load(ordering: .acquiring)
        let count = min(frames, capacity - (write - read))
        if count < frames { dropped.wrappingAdd(frames - count, ordering: .relaxed) }
        guard count > 0 else { return }
        for frame in 0..<count {
            var sum: Float = 0
            for channel in 0..<channels { sum += sample(frame, channel) }
            storage[(write + frame) & mask] = sum * scale
        }
        writeIndex.store(write + count, ordering: .releasing)
    }

    func read(into destination: UnsafeMutablePointer<Float>, maxFrames: Int) -> Int {
        let read = readIndex.load(ordering: .relaxed)
        let write = writeIndex.load(ordering: .acquiring)
        let count = min(maxFrames, write - read)
        guard count > 0 else { return 0 }
        for frame in 0..<count { destination[frame] = storage[(read + frame) & mask] }
        readIndex.store(read + count, ordering: .releasing)
        return count
    }
}
