import Foundation

/// What a given hardware model is physically capable of.
///
/// Capabilities drive which controls the UI shows and which display a
/// "not available on this model" note. They describe the *hardware*, not what
/// this app can currently *command* — in v1 all writes are gated behind
/// read-only mode and the experimental-command confirmation regardless of
/// capability (see `DeviceCommandSet` and `WriteOptions`).
struct DeviceCapabilities: Codable, Sendable, Equatable {
    /// Whether the model exposes a brightness control at all.
    var supportsBrightness: Bool
    /// Number of discrete brightness steps. Valid levels are `0...(count - 1)`.
    var brightnessLevelCount: Int
    /// Electrochromic dimming levels available, or `[]` if the model has none.
    var tintLevels: [TintLevel]
    /// On-device 3DoF anchoring (Anchor/Follow handled by the glasses, not host).
    var supportsOnboard3DoF: Bool
    /// Side View (corner picture-in-picture) window.
    var supportsSideView: Bool
    /// Ultra-wide curved virtual canvas.
    var supportsUltrawide: Bool
    /// Display placement modes that make sense for this model.
    var supportedModes: [DisplayMode]
    /// Maximum advertised virtual screen size, in diagonal inches.
    var maxScreenSizeInches: Double
    /// Free-form note shown in Setup / Advanced.
    var notes: String

    var supportsTint: Bool { !tintLevels.isEmpty }

    /// A reasonable mid brightness for "recommend settings".
    var defaultBrightnessLevel: Int {
        guard supportsBrightness, brightnessLevelCount > 0 else { return 0 }
        return brightnessLevelCount / 2
    }

    /// Clamp an arbitrary brightness level into the valid range for this model.
    func clampBrightness(_ level: Int) -> Int {
        guard supportsBrightness, brightnessLevelCount > 0 else { return 0 }
        return min(max(level, 0), brightnessLevelCount - 1)
    }
}

extension DeviceCapabilities {
    /// One-series glasses: electrochromic dimming + on-device 3DoF.
    static func oneSeries(maxScreenSizeInches: Double, ultrawide: Bool, notes: String) -> DeviceCapabilities {
        DeviceCapabilities(
            supportsBrightness: true,
            brightnessLevelCount: 8,
            tintLevels: TintLevel.allCases,
            supportsOnboard3DoF: true,
            supportsSideView: true,
            supportsUltrawide: ultrawide,
            supportedModes: ultrawide ? DisplayMode.allCases : [.follow, .anchored, .sideView],
            maxScreenSizeInches: maxScreenSizeInches,
            notes: notes
        )
    }

    /// Air-series glasses: host-driven spatial features, optional electrochromic film.
    static func airSeries(maxScreenSizeInches: Double, electrochromic: Bool, notes: String) -> DeviceCapabilities {
        DeviceCapabilities(
            supportsBrightness: true,
            brightnessLevelCount: 8,
            tintLevels: electrochromic ? TintLevel.allCases : [],
            supportsOnboard3DoF: false,
            supportsSideView: false,
            supportsUltrawide: false,
            supportedModes: [.follow],
            maxScreenSizeInches: maxScreenSizeInches,
            notes: notes
        )
    }

    /// A connected device whose product ID we don't recognize.
    static let unknown = DeviceCapabilities(
        supportsBrightness: false,
        brightnessLevelCount: 0,
        tintLevels: [],
        supportsOnboard3DoF: false,
        supportsSideView: false,
        supportsUltrawide: false,
        supportedModes: [],
        maxScreenSizeInches: 0,
        notes: "Unrecognized XREAL device. Shown for information only; controls are disabled."
    )
}
