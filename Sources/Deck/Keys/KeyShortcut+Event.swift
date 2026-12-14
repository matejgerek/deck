import AppKit
import Carbon.HIToolbox
import DeckState

extension KeyShortcut {
    init?(event: NSEvent) {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        var modifiers: KeyModifiers = []
        if flags.contains(.command) { modifiers.insert(.command) }
        if flags.contains(.shift) { modifiers.insert(.shift) }
        if flags.contains(.option) { modifiers.insert(.option) }
        if flags.contains(.control) { modifiers.insert(.control) }
        if let key = Self.namedKey(Int(event.keyCode)) {
            self.init(key, modifiers: modifiers)
            return
        }
        // Slovak, Czech and French layouts type letters on the number row and need Shift for digits.
        if let digit = Self.digit(Int(event.keyCode)) {
            self.init(.character(digit), modifiers: modifiers.subtracting(.shift))
            return
        }
        // A shifted symbol counts as itself, even where its key types a letter without Shift, as ú and / on Slovak.
        if modifiers.contains(.shift), let shifted = event.characters(byApplyingModifiers: .shift)?.first, !shifted.isLetter {
            self.init(.character(shifted), modifiers: modifiers.subtracting(.shift))
            return
        }
        guard let base = event.characters(byApplyingModifiers: [])?.first else { return nil }
        self.init(.character(Character(base.lowercased())), modifiers: modifiers)
    }

    private static func digit(_ code: Int) -> Character? {
        let row = [kVK_ANSI_0, kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5, kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9]
        let pad = [
            kVK_ANSI_Keypad0, kVK_ANSI_Keypad1, kVK_ANSI_Keypad2, kVK_ANSI_Keypad3, kVK_ANSI_Keypad4,
            kVK_ANSI_Keypad5, kVK_ANSI_Keypad6, kVK_ANSI_Keypad7, kVK_ANSI_Keypad8, kVK_ANSI_Keypad9,
        ]
        guard let value = row.firstIndex(of: code) ?? pad.firstIndex(of: code) else { return nil }
        return Character(String(value))
    }

    private static func namedKey(_ code: Int) -> Key? {
        switch code {
        case kVK_Return, kVK_ANSI_KeypadEnter: .enter
        case kVK_Escape: .escape
        case kVK_Tab: .tab
        case kVK_Space: .space
        case kVK_Delete, kVK_ForwardDelete: .delete
        case kVK_UpArrow: .up
        case kVK_DownArrow: .down
        case kVK_LeftArrow: .left
        case kVK_RightArrow: .right
        default: nil
        }
    }
}
