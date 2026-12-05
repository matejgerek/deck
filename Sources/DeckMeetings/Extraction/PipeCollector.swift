import Foundation

final class PipeCollector: @unchecked Sendable {
    private let group = DispatchGroup()
    private var data = Data()

    init(_ pipe: Pipe) {
        let handle = pipe.fileHandleForReading
        group.enter()
        DispatchQueue.global().async { [self] in
            data = (try? handle.readToEnd()) ?? Data()
            group.leave()
        }
    }

    func wait() -> Data {
        group.wait()
        return data
    }
}
