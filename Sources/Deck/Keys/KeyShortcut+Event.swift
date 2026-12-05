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
        guard let base = event.characters(byApplyingModifiers: [])?.first else { return nil }
        if base.isLetter || !modifiers.contains(.shift) {
            self.init(.character(Character(base.lowercased())), modifiers: modifiers)
            return
        }
        guard let shifted = event.characters(byApplyingModifiers: .shift)?.first else { return nil }
        self.init(.character(shifted), modifiers: modifiers.subtracting(.shift))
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
