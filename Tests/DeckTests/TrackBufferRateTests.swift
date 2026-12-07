@testable import DeckCapture
import Foundation
import Testing

struct TrackBufferRateTests {
    @Test func recordsAtTheDeliveredRateOnceItIsMeasured() {
        let ring = SampleRing(sampleRate: 48_000)
        let buffer = TrackBuffer(channel: "system", now: ContinuousClock().now)
        buffer.attach(ring)
        let output = UnsafeMutablePointer<Float>.allocate(capacity: 4_800)
        let input = UnsafeMutablePointer<Float>.allocate(capacity: 2_400)
        defer {
            output.deallocate()
            input.deallocate()
        }
        input.update(repeating: 0.25, count: 2_400)
        var zeroFilledAt15 = 0
        for tick in 1...300 {
            ring.write(interleaved: input, frames: 2_400, channels: 1)
            _ = buffer.pull(at: Double(tick) / 10)
            buffer.render(into: output, count: 4_800, flush: false)
            if tick == 150 { zeroFilledAt15 = buffer.diagnostics.zeroFilledFrames }
        }
        #expect(buffer.inputRate == 24_000)
        #expect(buffer.diagnostics.initialSampleRate == 48_000)
        #expect(buffer.diagnostics.rateChanges.map(\.reason) == ["attached", "measured"])
        #expect(buffer.diagnostics.rateChanges.last?.sampleRate == 24_000)
        #expect(buffer.diagnostics.zeroFilledFrames - zeroFilledAt15 < 4_800)
    }

    @Test func keepsBufferedAudioWhenTheDeviceReportsANewRate() {
        let ring = SampleRing(sampleRate: 48_000)
        let buffer = TrackBuffer(channel: "system", now: ContinuousClock().now)
        buffer.attach(ring)
        let input = UnsafeMutablePointer<Float>.allocate(capacity: 9_600)
        defer { input.deallocate() }
        input.update(repeating: 0.25, count: 9_600)
        ring.write(interleaved: input, frames: 9_600, channels: 1)
        _ = buffer.pull(at: 0.1)
        let backlog = buffer.backlog
        buffer.setRate(24_000)
        #expect(buffer.backlog == backlog)
        #expect(buffer.inputRate == 24_000)
        ring.write(interleaved: input, frames: 2_400, channels: 1)
        _ = buffer.pull(at: 0.2)
        #expect(buffer.backlog > backlog + 4_000)
        #expect(buffer.diagnostics.rateChanges.map(\.reason) == ["attached", "device"])
    }

    @Test func countsUnderrunsAndDroppedFramesAcrossRings() {
        let first = SampleRing(sampleRate: 48_000, minimumSeconds: 0.1)
        let buffer = TrackBuffer(channel: "mic", now: ContinuousClock().now)
        buffer.attach(first)
        let input = UnsafeMutablePointer<Float>.allocate(capacity: 16_384)
        let output = UnsafeMutablePointer<Float>.allocate(capacity: 4_800)
        defer {
            input.deallocate()
            output.deallocate()
        }
        input.update(repeating: 0.1, count: 16_384)
        first.write(interleaved: input, frames: 16_384, channels: 1)
        let dropped = first.droppedFrames
        #expect(dropped > 0)
        buffer.attach(SampleRing(sampleRate: 16_000))
        buffer.render(into: output, count: 4_800, flush: false)
        buffer.render(into: output, count: 4_800, flush: false)
        buffer.render(into: output, count: 4_800, flush: false)
        #expect(buffer.diagnostics.droppedFrames == dropped)
        #expect(buffer.diagnostics.zeroFilledFrames > 0)
        #expect(buffer.inputRate == 16_000)
    }
}
