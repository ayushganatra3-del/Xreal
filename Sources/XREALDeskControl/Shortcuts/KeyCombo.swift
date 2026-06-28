import AppKit
import Carbon.HIToolbox

/// A key + modifier combination for a global hotkey.
///
/// Stores the hardware `keyCode` plus the device-independent modifier flags, with
/// a precomputed `keyLabel` so display doesn't depend on the current keyboard
/// layout. Convertible to the Carbon modifier mask used by `RegisterEventHotKey`.
struct KeyCombo: Codable, Equatable, Hashable {
    var keyCode: UInt16
    var modifierFlagsRawValue: UInt
    var keyLabel: String

    init(keyCode: UInt16, modifiers: NSEvent.ModifierFlags, keyLabel: String) {
        self.keyCode = keyCode
        self.modifierFlagsRawValue = modifiers.intersection(.deviceIndependentFlagsMask).rawValue
        self.keyLabel = keyLabel
    }

    /// Build from a recorded key-down event. Returns `nil` if no modifier is held
    /// (global hotkeys require at least one modifier).
    init?(event: NSEvent) {
        let mods = event.modifierFlags.intersection([.command, .option, .control, .shift])
        guard !mods.isEmpty else { return nil }
        self.init(keyCode: event.keyCode, modifiers: mods, keyLabel: KeyCombo.label(for: event))
    }

    var modifierFlags: NSEvent.ModifierFlags { NSEvent.ModifierFlags(rawValue: modifierFlagsRawValue) }

    /// Carbon modifier mask for `RegisterEventHotKey`.
    var carbonModifiers: UInt32 {
        var result: UInt32 = 0
        if modifierFlags.contains(.command) { result |= UInt32(cmdKey) }
        if modifierFlags.contains(.option)  { result |= UInt32(optionKey) }
        if modifierFlags.contains(.control) { result |= UInt32(controlKey) }
        if modifierFlags.contains(.shift)   { result |= UInt32(shiftKey) }
        return result
    }

    /// Human-readable form, e.g. "⌃⌥T".
    var displayString: String {
        var result = ""
        if modifierFlags.contains(.control) { result += "⌃" }
        if modifierFlags.contains(.option)  { result += "⌥" }
        if modifierFlags.contains(.shift)   { result += "⇧" }
        if modifierFlags.contains(.command) { result += "⌘" }
        result += keyLabel
        return result
    }

    static func label(for event: NSEvent) -> String {
        if let special = specialKeyLabels[event.keyCode] { return special }
        let characters = event.charactersIgnoringModifiers?.uppercased() ?? ""
        return characters.isEmpty ? "Key \(event.keyCode)" : characters
    }

    private static let specialKeyLabels: [UInt16: String] = [
        0x7E: "↑", 0x7D: "↓", 0x7B: "←", 0x7C: "→",
        0x31: "Space", 0x24: "↩", 0x30: "⇥", 0x33: "⌫", 0x35: "⎋",
        0x73: "↖", 0x77: "↘", 0x74: "⇞", 0x79: "⇟",
    ]
}
