import SwiftUI

/// Presentation helpers shared by the views.
enum Format {
    /// Brightness as a 0–100% string from a discrete level and step count.
    static func brightnessPercent(level: Int, count: Int) -> String {
        guard count > 1 else { return "—" }
        let pct = Int((Double(level) / Double(count - 1) * 100).rounded())
        return "\(pct)%"
    }

    static func brightnessLevel(level: Int, count: Int) -> String {
        guard count > 0 else { return "—" }
        return "Level \(level + 1)/\(count)"
    }

    static func inches(_ value: Double) -> String { "\(Int(value.rounded()))\"" }

    static func meters(_ value: Double) -> String { String(format: "%.1f m", value) }
}

extension DeviceCapabilities {
    /// Brightness as a 0–100% string for the current level.
    func brightnessPercent(_ level: Int) -> String {
        Format.brightnessPercent(level: level, count: brightnessLevelCount)
    }
}

extension SupportTier {
    var color: Color {
        switch self {
        case .recommended: return .green
        case .compatible:  return .blue
        case .unsupported: return .orange
        }
    }
}

extension ConnectionState {
    var indicatorColor: Color {
        switch self {
        case .connected:    return .green
        case .scanning:     return .yellow
        case .disconnected: return .secondary
        case .unsupported:  return .orange
        case .error:        return .red
        }
    }
}
