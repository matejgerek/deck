import Foundation

struct ConversationDetector: Sendable {
    private var microphone = VoiceActivity()
    private var system = VoiceActivity()

    var inConversation: Bool { microphone.isActive || system.isActive }

    mutating func observe(microphone micRMS: Float, system systemRMS: Float) {
        microphone.observe(rms: micRMS)
        system.observe(rms: systemRMS)
    }
}
