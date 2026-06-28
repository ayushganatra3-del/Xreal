import Foundation

/// A single control intent the user can express through the UI.
///
/// `DeviceManager` always updates its local desired state for a command, then
/// attempts to transmit it. Whether the transmit reaches the hardware depends on
/// connection, read-only mode, experimental confirmation, and whether the active
/// `DeviceCommandSet` knows how to encode it.
enum DeviceCommand: Equatable, Sendable {
    case setBrightness(Int)
    case setTint(TintLevel)
    case setScreenSize(Double)
    case setScreenDistance(Double)
    case setScreenPosition(ScreenPosition)
    case setAnchored(Bool)
    case setSideView(Bool)
    case setUltrawide(Bool)
    case recenter

    var displayName: String {
        switch self {
        case .setBrightness:      return "Set brightness"
        case .setTint:            return "Set tint"
        case .setScreenSize:      return "Set screen size"
        case .setScreenDistance:  return "Set screen distance"
        case .setScreenPosition:  return "Set screen position"
        case .setAnchored:        return "Set anchor"
        case .setSideView:        return "Set Side View"
        case .setUltrawide:       return "Set Ultrawide"
        case .recenter:           return "Recenter"
        }
    }

    /// In v1 every write to the glasses is experimental: the control protocol is
    /// undocumented and unverified, so all commands require explicit opt-in.
    var isExperimental: Bool { true }
}

/// Caller-supplied permissions for a transmit attempt.
struct WriteOptions: Sendable, Equatable {
    /// Send even though read-only mode is on (an explicit, logged override).
    var bypassReadOnly: Bool
    /// The user has confirmed running an experimental command.
    var experimentalConfirmed: Bool

    init(bypassReadOnly: Bool = false, experimentalConfirmed: Bool = false) {
        self.bypassReadOnly = bypassReadOnly
        self.experimentalConfirmed = experimentalConfirmed
    }

    /// Default for routine UI changes: never overrides read-only, never confirms
    /// experimental. This makes the safe path the default path.
    static let `default` = WriteOptions()

    /// For the Advanced tab's deliberate experimental actions.
    static let confirmedExperimental = WriteOptions(bypassReadOnly: true, experimentalConfirmed: true)
}

/// The result of attempting to transmit a command to the hardware.
///
/// The local desired state is updated regardless; this describes only what
/// happened on the wire, so the UI can be honest about it.
enum TransmitOutcome: Equatable, Sendable {
    case sent(DeviceCommand)
    case skippedReadOnly(DeviceCommand)
    case skippedNeedsConfirmation(DeviceCommand)
    case unsupported(DeviceCommand)
    case notConnected
    case failed(DeviceCommand, String)

    var didReachHardware: Bool {
        if case .sent = self { return true }
        return false
    }

    var message: String {
        switch self {
        case let .sent(c):
            return "Sent: \(c.displayName)."
        case let .skippedReadOnly(c):
            return "Read-only: \(c.displayName) saved locally but not sent."
        case let .skippedNeedsConfirmation(c):
            return "\(c.displayName) needs confirmation before it can run."
        case let .unsupported(c):
            return "\(c.displayName) isn't supported on this model yet (saved locally)."
        case .notConnected:
            return "No glasses connected — change saved locally."
        case let .failed(c, reason):
            return "\(c.displayName) failed: \(reason)"
        }
    }
}
