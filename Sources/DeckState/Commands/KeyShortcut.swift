import Foundation

public struct KeyShortcut: Hashable, Sendable {
    public var key: Key
    public var modifiers: KeyModifiers

    public init(_ key: Key, modifiers: KeyModifiers = []) {
        self.key = key
        self.modifiers = modifiers
    }

    public var normalized: KeyShortcut {
        guard case let .character(character) = key else { return self }
        if character.isLetter {
            let lower = Character(character.lowercased())
            return KeyShortcut(.character(lower), modifiers: character.isUppercase ? modifiers.union(.shift) : modifiers)
        }
        return KeyShortcut(key, modifiers: modifiers.subtracting(.shift))
    }
}
