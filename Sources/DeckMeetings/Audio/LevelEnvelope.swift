import Foundation

struct LevelEnvelope: Hashable, Sendable {
    static let window = 0.5

    let mic: [Float]
    let system: [Float]
    let micSpeechLevel: Float
    let systemSpeechLevel: Float

    init(mic: [Float], system: [Float]) {
        self.mic = mic
        self.system = system
        micSpeechLevel = Self.percentile(mic, 0.9)
        systemSpeechLevel = Self.percentile(system, 0.9)
    }

    func gains(maximum: Float = 4) -> [AudioRole: Float] {
        let micLevel = micSpeechLevel
        let systemLevel = systemSpeechLevel
        guard micLevel > 0, systemLevel > 0 else { return [:] }
        if micLevel < systemLevel {
            return [.mic: min(maximum, systemLevel / micLevel)]
        }
        return [.system: min(maximum, micLevel / systemLevel)]
    }

    func micDominance(from start: Double, to end: Double) -> (sum: Double, count: Int) {
        let micLevel = max(micSpeechLevel, 1e-6)
        let systemLevel = max(systemSpeechLevel, 1e-6)
        let first = max(0, Int(start / Self.window))
        let last = min(min(mic.count, system.count) - 1, Int(end / Self.window))
        guard first <= last else { return (0, 0) }
        var sum = 0.0
        for index in first...last {
            let micValue = Double(mic[index] / micLevel)
            let systemValue = Double(system[index] / systemLevel)
            sum += micValue / (micValue + systemValue + 0.05)
        }
        return (sum, last - first + 1)
    }

    static func percentile(_ values: [Float], _ fraction: Double) -> Float {
        let sorted = values.filter { $0 > 0 }.sorted()
        guard !sorted.isEmpty else { return 0 }
        return sorted[min(sorted.count - 1, Int(Double(sorted.count) * fraction))]
    }
}
