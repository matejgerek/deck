import Foundation

public protocol OptionMenu {
    associatedtype Option: Hashable
    var options: [Option] { get }
    var selected: Int { get set }
}

extension OptionMenu {
    mutating func move(by offset: Int) {
        let count = options.count
        guard count > 0 else { return }
        selected = (selected + offset + count) % count
    }
}
