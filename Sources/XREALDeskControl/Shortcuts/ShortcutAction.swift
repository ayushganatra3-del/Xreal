import AppKit

/// A user-triggerable global action bound to a keyboard shortcut.
enum ShortcutAction: String, CaseIterable, Codable, Identifiable {
    case increaseBrightness
    case decreaseBrightness
    case cycleTint
    case toggleMovieMode
    case recenter
    case toggleTransparency

    var id: String { rawValue }

    var title: String {
        switch self {
        case .increaseBrightness: return "Increase brightness"
        case .decreaseBrightness: return "Decrease brightness"
        case .cycleTint:          return "Cycle tint"
        case .toggleMovieMode:    return "Toggle Movie mode"
        case .recenter:           return "Recenter"
        case .toggleTransparency: return "Toggle transparency"
        }
    }

    var symbolName: String {
        switch self {
        case .increaseBrightness: return "sun.max"
        case .decreaseBrightness: return "sun.min"
        case .cycleTint:          return "circle.lefthalf.filled"
        case .toggleMovieMode:    return "film"
        case .recenter:           return "scope"
        case .toggleTransparency: return "eye"
        }
    }

    /// Default global hotkey (all use ⌃⌥ as a low-collision base).
    var defaultCombo: KeyCombo {
        switch self {
        case .increaseBrightness: return KeyCombo(keyCode: 0x7E, modifiers: [.control, .option], keyLabel: "↑")
        case .decreaseBrightness: return KeyCombo(keyCode: 0x7D, modifiers: [.control, .option], keyLabel: "↓")
        case .cycleTint:          return KeyCombo(keyCode: 0x11, modifiers: [.control, .option], keyLabel: "T")
        case .toggleMovieMode:    return KeyCombo(keyCode: 0x2E, modifiers: [.control, .option], keyLabel: "M")
        case .recenter:           return KeyCombo(keyCode: 0x0F, modifiers: [.control, .option], keyLabel: "R")
        case .toggleTransparency: return KeyCombo(keyCode: 0x29, modifiers: [.control, .option], keyLabel: ";")
        }
    }
}
