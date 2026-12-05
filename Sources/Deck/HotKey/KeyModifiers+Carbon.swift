import Carbon.HIToolbox
import DeckState

extension KeyModifiers {
    var carbonFlags: UInt32 {
        var flags = 0
        if contains(.command) { flags |= cmdKey }
        if contains(.shift) { flags |= shiftKey }
        if contains(.option) { flags |= optionKey }
        if contains(.control) { flags |= controlKey }
        return UInt32(flags)
    }
}
