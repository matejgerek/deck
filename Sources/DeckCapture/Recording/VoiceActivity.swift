import Foundation

struct VoiceActivity: Sendable {
    static let tick: TimeInterval = 0.1
    static let voiceThreshold = Float(pow(10, -50.0 / 20))
    private static let window = Int((30 / tick).rounded())
    private static let needed = Int((3 / tick).rounded())

    private var loud: [Bool]
    private var next = 0
    private var loudTicks = 0

    init() {
        loud = Array(repeating: false, count: Self.window)
    }

    var isActive: Bool { loudTicks >= Self.needed }

    mutating func observe(rms: Float) {
        let isLoud = rms > Self.voiceThreshold
        if loud[next] { loudTicks -= 1 }
        if isLoud { loudTicks += 1 }
        loud[next] = isLoud
        next = (next + 1) % Self.window
    }
}
