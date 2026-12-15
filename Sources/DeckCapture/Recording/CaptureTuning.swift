import Foundation

struct CaptureTuning: Sendable {
    static let standard = CaptureTuning()

    // Measured on a MacBook Pro: the plain input fails for ~0.4 s after voice processing fails to start, and an
    // engine started at the edge of that window runs without ever delivering audio.
    var settleAfterVoiceProcessingFailure = Duration.seconds(1)
    var microphoneStallLimit = Duration.seconds(3)
    var watchdogInterval = Duration.seconds(2)
    var stallReopenLimit = 3
    var reopensSilentMicrophone = true
    // The stress probe's stand-in for an engine that runs without ever delivering audio: the first microphone
    // opened in a recording drops every buffer.
    var deafFirstMicrophone = false
}
