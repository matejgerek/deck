import Foundation

public protocol LoginItemControl: Sendable {
    var state: LoginItemState { get }
    func setEnabled(_ enabled: Bool) throws
}
