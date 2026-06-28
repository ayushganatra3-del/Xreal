import Foundation

/// How well DeskControl understands a given model.
enum SupportTier: String, Codable, Sendable {
    /// Designed and tested around this model (One series).
    case recommended
    /// Detected and shows relevant controls, but less complete (Air series).
    case compatible
    /// Vendor matches XREAL but the product ID is unknown.
    case unsupported

    var label: String {
        switch self {
        case .recommended: return "Recommended"
        case .compatible:  return "Compatible"
        case .unsupported: return "Unsupported"
        }
    }
}

/// A known XREAL glasses model.
enum XREALModel: String, CaseIterable, Codable, Sendable, Identifiable {
    case onePro
    case one
    case oneS
    case air
    case air2
    case air2Pro
    case air2Ultra

    var id: String { rawValue }

    enum Family: String, Codable, Sendable {
        case one
        case air
    }

    var family: Family {
        switch self {
        case .onePro, .one, .oneS:
            return .one
        case .air, .air2, .air2Pro, .air2Ultra:
            return .air
        }
    }

    var displayName: String {
        switch self {
        case .onePro:    return "XREAL One Pro"
        case .one:       return "XREAL One"
        case .oneS:      return "XREAL One S"
        case .air:       return "XREAL Air"
        case .air2:      return "XREAL Air 2"
        case .air2Pro:   return "XREAL Air 2 Pro"
        case .air2Ultra: return "XREAL Air 2 Ultra"
        }
    }

    var supportTier: SupportTier {
        switch family {
        case .one: return .recommended
        case .air: return .compatible
        }
    }

    var capabilities: DeviceCapabilities {
        switch self {
        case .onePro:
            return .oneSeries(
                maxScreenSizeInches: 171,
                ultrawide: true,
                notes: "Sony 0.55\" Micro-OLED, up to 700 nits, X1 spatial chip with native 3DoF."
            )
        case .one:
            return .oneSeries(
                maxScreenSizeInches: 147,
                ultrawide: false,
                notes: "X1 spatial chip with native 3DoF and three-level electrochromic dimming."
            )
        case .oneS:
            return .oneSeries(
                maxScreenSizeInches: 147,
                ultrawide: false,
                notes: "Lightweight One-series variant with on-device 3DoF and electrochromic dimming."
            )
        case .air:
            return .airSeries(
                maxScreenSizeInches: 130,
                electrochromic: false,
                notes: "First-gen Air. No on-device 3DoF or electrochromic film; spatial features are host-driven."
            )
        case .air2:
            return .airSeries(
                maxScreenSizeInches: 130,
                electrochromic: false,
                notes: "Air 2. Brighter panel; spatial features are host-driven."
            )
        case .air2Pro:
            return .airSeries(
                maxScreenSizeInches: 130,
                electrochromic: true,
                notes: "Air 2 Pro adds three-level electrochromic dimming. Spatial features are host-driven."
            )
        case .air2Ultra:
            return .airSeries(
                maxScreenSizeInches: 140,
                electrochromic: false,
                notes: "Air 2 Ultra developer device with onboard cameras for 6DoF (host SLAM)."
            )
        }
    }
}

/// Maps connected USB hardware to a known `XREALModel`.
///
/// Vendor ID and product IDs are sourced from open-source XREAL/Nreal drivers
/// (e.g. wheaney/XRLinuxDriver). Treat any single PID as best-effort: XREAL has
/// shipped multiple board revisions per model, and these should be verified
/// against your own hardware via the Advanced tab's raw device info.
enum XREALModelRegistry {
    /// XREAL / Nreal USB vendor ID.
    static let vendorID = 0x3318

    /// Known product-ID → model table.
    static let knownModels: [USBIdentifier: XREALModel] = [
        USBIdentifier(vendorID: vendorID, productID: 0x0424): .air,
        USBIdentifier(vendorID: vendorID, productID: 0x0428): .air2,
        USBIdentifier(vendorID: vendorID, productID: 0x0432): .air2Pro,
        USBIdentifier(vendorID: vendorID, productID: 0x0426): .air2Ultra,
        USBIdentifier(vendorID: vendorID, productID: 0x0435): .onePro,
        USBIdentifier(vendorID: vendorID, productID: 0x0436): .onePro,
        USBIdentifier(vendorID: vendorID, productID: 0x0437): .one,
        USBIdentifier(vendorID: vendorID, productID: 0x0438): .one,
        USBIdentifier(vendorID: vendorID, productID: 0x043d): .oneS,
        USBIdentifier(vendorID: vendorID, productID: 0x043e): .oneS,
    ]

    /// Returns the known model for an identifier, or `nil` if unrecognized.
    static func model(for identifier: USBIdentifier) -> XREALModel? {
        knownModels[identifier]
    }

    static func model(forVendorID vendorID: Int, productID: Int) -> XREALModel? {
        model(for: USBIdentifier(vendorID: vendorID, productID: productID))
    }

    /// Whether a vendor ID belongs to XREAL/Nreal hardware.
    static func isXREALVendor(_ vendorID: Int) -> Bool {
        vendorID == self.vendorID
    }
}
