import Foundation

public enum AudioCaptureAccess {
    public enum Status: Sendable, Equatable {
        case granted
        case denied
        case notDetermined
        case unknown
    }

    private typealias Preflight = @convention(c) (CFString, CFDictionary?) -> Int
    private typealias Request = @convention(c) (CFString, CFDictionary?, @escaping @Sendable (Bool) -> Void) -> Void

    private static let service = "kTCCServiceAudioCapture"
    private static let workedKey = "capture.systemAudioTapStarted"

    private nonisolated(unsafe) static let library = dlopen(
        "/System/Library/PrivateFrameworks/TCC.framework/Versions/A/TCC", RTLD_NOW
    )

    public static var status: Status {
        if let preflight = symbol("TCCAccessPreflight", as: Preflight.self) {
            switch preflight(service as CFString, nil) {
            case 0: return .granted
            case 1: return .denied
            default: return .notDetermined
            }
        }
        return UserDefaults.standard.bool(forKey: workedKey) ? .granted : .unknown
    }

    public static func request() async -> Bool {
        guard let request = symbol("TCCAccessRequest", as: Request.self) else { return false }
        return await withCheckedContinuation { continuation in
            request(service as CFString, nil) { granted in continuation.resume(returning: granted) }
        }
    }

    static func noteTapStarted() {
        UserDefaults.standard.set(true, forKey: workedKey)
    }

    private static func symbol<T>(_ name: String, as type: T.Type) -> T? {
        guard let library, let pointer = dlsym(library, name) else { return nil }
        return unsafeBitCast(pointer, to: type)
    }
}
