import Foundation

public protocol SecretStore: Sendable {
    func contains(_ kind: SecretKind) -> Bool
    func read(_ kind: SecretKind) -> String?
    func save(_ value: String, for kind: SecretKind) throws
    func remove(_ kind: SecretKind) throws
}
