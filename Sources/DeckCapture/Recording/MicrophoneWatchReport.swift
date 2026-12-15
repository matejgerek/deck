import Foundation

struct MicrophoneWatchReport: Encodable, Sendable {
    var longestSilenceSeconds: Double = 0
    var reopens = 0
    var deliveringAtEnd = false
}
