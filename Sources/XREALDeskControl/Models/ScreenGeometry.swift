import Foundation

/// Horizontal/vertical offset of the virtual screen, each normalized to -1...1
/// (0 = centered, negative = left/down, positive = right/up).
struct ScreenPosition: Codable, Sendable, Equatable {
    var horizontal: Double
    var vertical: Double

    static let centered = ScreenPosition(horizontal: 0, vertical: 0)

    func clamped() -> ScreenPosition {
        ScreenPosition(
            horizontal: min(max(horizontal, ScreenGeometry.positionRange.lowerBound), ScreenGeometry.positionRange.upperBound),
            vertical: min(max(vertical, ScreenGeometry.positionRange.lowerBound), ScreenGeometry.positionRange.upperBound)
        )
    }
}

/// Shared ranges and defaults for screen geometry controls.
enum ScreenGeometry {
    static let positionRange: ClosedRange<Double> = -1.0...1.0
    /// Virtual screen distance, in meters.
    static let distanceRange: ClosedRange<Double> = 1.0...6.0
    static let defaultDistanceMeters: Double = 4.0
    /// Smallest selectable virtual screen, in diagonal inches.
    static let minScreenSizeInches: Double = 32.0
    static let defaultScreenSizeInches: Double = 120.0

    static func clampDistance(_ meters: Double) -> Double {
        min(max(meters, distanceRange.lowerBound), distanceRange.upperBound)
    }

    static func clampSize(_ inches: Double, max maxInches: Double) -> Double {
        let upper = max(minScreenSizeInches, maxInches)
        return min(Swift.max(inches, minScreenSizeInches), upper)
    }
}
