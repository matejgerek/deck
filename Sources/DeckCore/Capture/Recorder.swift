import Foundation

public protocol Recorder: Sendable {
    var status: AsyncStream<RecordingStatus> { get }
    var micActivity: AsyncStream<Bool> { get }
    var health: Health { get async }
    func start(into folder: URL) async throws
    func stop() async throws
}
