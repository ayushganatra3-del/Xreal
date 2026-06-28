import SwiftUI

/// Electrochromic dimming level for XREAL One–series glasses.
///
/// XREAL One / One Pro expose three hardware dimming levels. The marketing
/// names — Clear, Shade, Theatre — are mirrored here. Air-series glasses (except
/// the Air 2 Pro) have no electrochromic film; `DeviceCapabilities.tintLevels`
/// reports `[]` for those models and the tint control is hidden.
enum TintLevel: String, CaseIterable, Codable, Sendable, Identifiable, Comparable {
    case clear
    case shade
    case theatre

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .clear:   return "Clear"
        case .shade:   return "Shade"
        case .theatre: return "Theatre"
        }
    }

    var detail: String {
        switch self {
        case .clear:
            return "Lightly tinted but see-through — best for working with your surroundings visible."
        case .shade:
            return "Like dark sunglasses — boosts contrast while you can still see around you."
        case .theatre:
            return "Fully blacks out the lenses for maximum contrast and immersion."
        }
    }

    var symbolName: String {
        switch self {
        case .clear:   return "sun.max"
        case .shade:   return "sun.min"
        case .theatre: return "moon.fill"
        }
    }

    /// Approximate lens opacity (0 = transparent, 1 = opaque) used only for the
    /// UI preview swatch. Not a hardware value.
    var previewOpacity: Double {
        switch self {
        case .clear:   return 0.15
        case .shade:   return 0.55
        case .theatre: return 0.92
        }
    }

    /// Ordering index, used for "cycle tint" and `Comparable`.
    var step: Int {
        switch self {
        case .clear:   return 0
        case .shade:   return 1
        case .theatre: return 2
        }
    }

    static func < (lhs: TintLevel, rhs: TintLevel) -> Bool { lhs.step < rhs.step }

    /// Next level in a wrap-around cycle, constrained to `available`.
    /// Falls back to the first available level when the current one is missing.
    func next(in available: [TintLevel]) -> TintLevel {
        guard !available.isEmpty else { return self }
        let ordered = available.sorted()
        guard let idx = ordered.firstIndex(of: self) else { return ordered[0] }
        return ordered[(idx + 1) % ordered.count]
    }
}
