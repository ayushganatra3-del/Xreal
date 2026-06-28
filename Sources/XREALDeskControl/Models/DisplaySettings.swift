import Foundation

/// The full set of display parameters DeskControl tracks for the glasses.
///
/// A `DisplaySettings` value represents the *desired* state. It is what profiles
/// store, what the controls mutate, and what `DeviceManager` attempts to apply to
/// the hardware (subject to read-only / experimental gating).
struct DisplaySettings: Codable, Sendable, Equatable {
    /// Discrete brightness level (0...capabilities.brightnessLevelCount - 1).
    var brightness: Int
    var tint: TintLevel
    var screenSizeInches: Double
    var screenDistanceMeters: Double
    var position: ScreenPosition
    /// On-device 3DoF anchoring on (Anchor) vs off (Follow).
    var anchored: Bool
    var sideViewEnabled: Bool
    var ultrawideEnabled: Bool

    init(
        brightness: Int = 4,
        tint: TintLevel = .clear,
        screenSizeInches: Double = ScreenGeometry.defaultScreenSizeInches,
        screenDistanceMeters: Double = ScreenGeometry.defaultDistanceMeters,
        position: ScreenPosition = .centered,
        anchored: Bool = false,
        sideViewEnabled: Bool = false,
        ultrawideEnabled: Bool = false
    ) {
        self.brightness = brightness
        self.tint = tint
        self.screenSizeInches = screenSizeInches
        self.screenDistanceMeters = screenDistanceMeters
        self.position = position
        self.anchored = anchored
        self.sideViewEnabled = sideViewEnabled
        self.ultrawideEnabled = ultrawideEnabled
    }

    static let `default` = DisplaySettings()

    /// Single human-readable mode derived from the placement flags.
    var primaryMode: DisplayMode {
        if ultrawideEnabled { return .ultrawide }
        if sideViewEnabled { return .sideView }
        return anchored ? .anchored : .follow
    }

    /// Returns a copy with placement flags set to express `mode`.
    func settingPrimaryMode(_ mode: DisplayMode) -> DisplaySettings {
        var copy = self
        switch mode {
        case .follow:
            copy.anchored = false
            copy.sideViewEnabled = false
            copy.ultrawideEnabled = false
        case .anchored:
            copy.anchored = true
            copy.sideViewEnabled = false
            copy.ultrawideEnabled = false
        case .sideView:
            copy.sideViewEnabled = true
            copy.ultrawideEnabled = false
        case .ultrawide:
            copy.ultrawideEnabled = true
            copy.sideViewEnabled = false
        }
        return copy
    }

    /// Returns a copy with every field constrained to what `capabilities` allows.
    func clamped(to capabilities: DeviceCapabilities) -> DisplaySettings {
        var copy = self
        copy.brightness = capabilities.clampBrightness(brightness)

        if capabilities.supportsTint {
            copy.tint = capabilities.tintLevels.contains(tint) ? tint : (capabilities.tintLevels.first ?? .clear)
        } else {
            copy.tint = .clear
        }

        copy.screenSizeInches = ScreenGeometry.clampSize(screenSizeInches, max: capabilities.maxScreenSizeInches)
        copy.screenDistanceMeters = ScreenGeometry.clampDistance(screenDistanceMeters)
        copy.position = position.clamped()

        copy.anchored = capabilities.supportsOnboard3DoF ? anchored : false
        copy.sideViewEnabled = capabilities.supportsSideView ? sideViewEnabled : false
        copy.ultrawideEnabled = capabilities.supportsUltrawide ? ultrawideEnabled : false
        return copy
    }
}
