import AVFoundation
import DeckCore
import Foundation

enum CapturePermissions {
    static let microphoneSettings = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone")
    static let audioCaptureSettings = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AudioCapture")

    static var microphoneAuthorization: String {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized: "authorized"
        case .denied: "denied"
        case .restricted: "restricted"
        case .notDetermined: "notDetermined"
        @unknown default: "unknown"
        }
    }

    static func health(systemFailure: CaptureError?, systemStayedSilent: Bool) -> Health {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .denied, .restricted:
            return .unavailable(
                reason: "Deck isn't allowed to use the microphone.",
                fix: HealthFix(title: "Open Microphone settings", url: microphoneSettings)
            )
        case .notDetermined:
            return .degraded(reason: "Deck will ask for microphone access when you first record.")
        case .authorized:
            break
        @unknown default:
            break
        }
        if let systemFailure {
            return .unavailable(
                reason: "Deck can't record system audio: \(systemFailure.description)",
                fix: HealthFix(title: "Open System Audio Recording settings", url: audioCaptureSettings)
            )
        }
        if systemStayedSilent {
            return .degraded(
                reason: "System audio was silent during the last recording. If a call was playing, allow Deck under System Audio Recording."
            )
        }
        return .ok
    }
}
