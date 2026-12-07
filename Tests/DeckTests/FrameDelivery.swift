@testable import DeckCapture
import Foundation

struct FrameDelivery {
    var chunk = 512
    var tick = 0.1
    var jitter = 0.0
    private(set) var time = 0.0
    private(set) var decisions: [(time: Double, rate: Double)] = []
    private var produced = 0.0
    private var seed: UInt64 = 0x9E37_79B9_7F4A_7C15

    init(chunk: Int = 512, jitter: Double = 0) {
        self.chunk = chunk
        self.jitter = jitter
    }

    var delivered: Int { Int(produced / Double(chunk)) * chunk }

    mutating func run(_ estimator: inout RateEstimator, seconds: Double, rate: Double) {
        let end = time + seconds
        while time < end {
            let step = max(0.01, tick + (nextUnit() * 2 - 1) * jitter)
            time += step
            produced += rate * step
            observe(&estimator)
        }
    }

    mutating func burst(_ frames: Int) {
        produced += Double(frames)
    }

    private mutating func observe(_ estimator: inout RateEstimator) {
        if let rate = estimator.observe(frames: delivered, at: time) {
            decisions.append((time, rate))
        }
    }

    private mutating func nextUnit() -> Double {
        seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Double(seed >> 11) / Double(1 << 53)
    }
}
