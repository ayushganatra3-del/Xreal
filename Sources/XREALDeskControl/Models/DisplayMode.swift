import SwiftUI

/// Primary placement / behavior mode of the virtual screen.
///
/// These are derived from the booleans on `DisplaySettings` (anchored,
/// sideViewEnabled, ultrawideEnabled) to give the menu-bar a single
/// human-readable "current mode" label, and are also offered as quick toggles.
enum DisplayMode: String, CaseIterable, Codable, Sendable, Identifiable {
    /// Screen follows your head smoothly (3DoF disabled / "Follow").
    case follow
    /// Screen is pinned in space (on-device 3DoF / "Anchor" / "Body Lock").
    case anchored
    /// Small picture-in-corner window ("Side View").
    case sideView
    /// Wide curved virtual canvas ("Ultrawide"), where supported.
    case ultrawide

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .follow:    return "Follow"
        case .anchored:  return "Anchored"
        case .sideView:  return "Side View"
        case .ultrawide: return "Ultrawide"
        }
    }

    var symbolName: String {
        switch self {
        case .follow:    return "figure.walk.motion"
        case .anchored:  return "pin.fill"
        case .sideView:  return "rectangle.inset.topright.filled"
        case .ultrawide: return "rectangle.expand.vertical"
        }
    }

    var detail: String {
        switch self {
        case .follow:    return "The screen tracks your head so it's always in front of you."
        case .anchored:  return "The screen stays fixed in space — look away and it stays put."
        case .sideView:  return "A small window tucked into a corner of your view."
        case .ultrawide: return "A wide, curved canvas for multitasking."
        }
    }
}
