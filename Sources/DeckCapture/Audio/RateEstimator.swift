import Foundation

struct RateEstimator {
    struct Tuning {
        var window = 5.0
        var warmup = 1.5
        var stallGap = 0.75
        var deviation = 0.05
        var snapTolerance = 0.03
        var confirmation = 2.0
    }

    struct Mark {
        var time: Double
        var frames: Int
    }

    static let standardRates: [Double] = [8_000, 11_025, 12_000, 16_000, 22_050, 24_000, 32_000, 44_100, 48_000, 88_200, 96_000]

    private(set) var rate: Double
    private(set) var measured: Double?
    private let tuning: Tuning
    private var marks: [Mark] = []
    private var last: Mark?
    private var lastProgress = 0.0
    private var countFrom = 0.0
    private var candidate: Double?
    private var candidateSince = 0.0

    init(rate: Double, tuning: Tuning = Tuning()) {
        self.rate = rate
        self.tuning = tuning
    }

    mutating func adopt(_ rate: Double) {
        self.rate = rate
        candidate = nil
    }

    mutating func restart() {
        marks.removeAll(keepingCapacity: true)
        last = nil
        measured = nil
        candidate = nil
    }

    mutating func observe(frames: Int, at time: Double) -> Double? {
        guard let previous = last, frames >= previous.frames, time >= previous.time else {
            restart()
            last = Mark(time: time, frames: frames)
            lastProgress = time
            countFrom = time + tuning.warmup
            return nil
        }
        last = Mark(time: time, frames: frames)
        if frames > previous.frames {
            if time - lastProgress >= tuning.stallGap {
                marks.removeAll(keepingCapacity: true)
                measured = nil
                candidate = nil
                countFrom = time + tuning.warmup
            }
            lastProgress = time
        } else if time - lastProgress >= tuning.stallGap {
            marks.removeAll(keepingCapacity: true)
            measured = nil
            candidate = nil
            return nil
        }
        guard time >= countFrom else { return nil }
        marks.append(Mark(time: time, frames: frames))
        while marks.count > 1, marks[1].time <= time - tuning.window { marks.removeFirst() }
        return decide(now: Mark(time: time, frames: frames))
    }

    private mutating func decide(now: Mark) -> Double? {
        guard let first = marks.first, now.time - first.time >= tuning.window * 0.95 else { return nil }
        let full = Self.rate(from: first, to: now)
        measured = full
        guard abs(full - rate) / rate > tuning.deviation else {
            candidate = nil
            return nil
        }
        let middle = marks.last { $0.time <= now.time - (now.time - first.time) / 2 } ?? first
        guard
            let snapped = snap(full),
            snapped != rate,
            snap(Self.rate(from: middle, to: now)) == snapped
        else {
            candidate = nil
            return nil
        }
        guard candidate == snapped else {
            candidate = snapped
            candidateSince = now.time
            return nil
        }
        guard now.time - candidateSince >= tuning.confirmation else { return nil }
        rate = snapped
        candidate = nil
        return snapped
    }

    private func snap(_ value: Double) -> Double? {
        guard let nearest = Self.standardRates.min(by: { abs($0 - value) / $0 < abs($1 - value) / $1 }) else { return nil }
        return abs(nearest - value) / nearest <= tuning.snapTolerance ? nearest : nil
    }

    private static func rate(from start: Mark, to end: Mark) -> Double {
        let span = end.time - start.time
        return span > 0 ? Double(end.frames - start.frames) / span : 0
    }
}
