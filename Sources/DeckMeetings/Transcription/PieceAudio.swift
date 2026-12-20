import Foundation

struct PieceAudio: Sendable {
    let layout: AudioLayout
    let gains: [AudioRole: Float]
    let mixer: AudioMixer
    let scratch: URL

    func url(for plan: PiecePlan) throws(MeetingsError) -> URL {
        let url = scratch.appending(path: "\(plan.baseKey).m4a")
        try mixer.export(layout, from: plan.start, to: plan.end, gains: gains, into: url)
        return url
    }

    func discard(_ plan: PiecePlan) {
        try? FileManager.default.removeItem(at: scratch.appending(path: "\(plan.baseKey).m4a"))
    }
}
