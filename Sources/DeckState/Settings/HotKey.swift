import Foundation

public struct HotKey: Hashable, Sendable, Codable, Identifiable {
    public var keyCode: UInt32
    public var modifiers: KeyModifiers
    public var keyName: String

    public init(keyCode: UInt32, modifiers: KeyModifiers, keyName: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.keyName = keyName
    }

    public var id: String { label }

    public var label: String { modifiers.symbols + keyName }

    public static let standard = HotKey(keyCode: 31, modifiers: [.command, .shift], keyName: "O")

    public static let presets: [HotKey] = [
        standard,
        HotKey(keyCode: 49, modifiers: [.control], keyName: "Space"),
        HotKey(keyCode: 49, modifiers: [.option], keyName: "Space"),
        HotKey(keyCode: 49, modifiers: [.command, .shift], keyName: "Space"),
        HotKey(keyCode: 2, modifiers: [.command, .shift], keyName: "D"),
        HotKey(keyCode: 2, modifiers: [.control, .option], keyName: "D"),
    ]
}
