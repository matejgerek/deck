import Foundation

struct LineReader {
    let descriptor: Int32
    let limit: Int
    private var buffer = Data()
    private var readOffset = 0
    private var scanOffset = 0
    private var scratch = [UInt8](repeating: 0, count: 64 * 1024)
    private var finished = false

    init(descriptor: Int32, limit: Int = .max) {
        self.descriptor = descriptor
        self.limit = limit
    }

    mutating func next() -> Data? {
        while true {
            if scanOffset < buffer.count,
               let newline = buffer[scanOffset...].firstIndex(of: UInt8(ascii: "\n")) {
                let length = newline - readOffset
                guard length <= limit else { return nil }
                var line = Data(buffer[readOffset..<newline])
                readOffset = newline + 1
                scanOffset = readOffset
                compactIfNeeded()
                if line.last == UInt8(ascii: "\r") { line.removeLast() }
                return line
            }
            scanOffset = buffer.count
            let buffered = buffer.count - readOffset
            if finished {
                guard buffered > 0, buffered <= limit else { return nil }
                var line = Data(buffer[readOffset...])
                buffer.removeAll(keepingCapacity: false)
                readOffset = 0
                scanOffset = 0
                if line.last == UInt8(ascii: "\r") { line.removeLast() }
                return line
            }
            guard buffered <= limit else { return nil }
            let count = scratch.withUnsafeMutableBytes { Darwin.read(descriptor, $0.baseAddress, $0.count) }
            if count > 0 {
                buffer.append(contentsOf: scratch[0..<count])
            } else if count < 0, errno == EINTR {
                continue
            } else {
                finished = true
            }
        }
    }

    private mutating func compactIfNeeded() {
        if readOffset >= buffer.count {
            buffer.removeAll(keepingCapacity: true)
            readOffset = 0
            scanOffset = 0
        } else if readOffset >= 32 * 1024 && readOffset * 2 >= buffer.count {
            buffer.removeSubrange(0..<readOffset)
            scanOffset -= readOffset
            readOffset = 0
        }
    }
}
