import Foundation

public protocol ActivityRecorder: Sendable {
    func record(_ event: ActivityEvent)
}
