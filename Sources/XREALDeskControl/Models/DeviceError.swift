import Foundation

/// Errors raised by the device/HID layer.
enum DeviceError: LocalizedError, Equatable {
    case notConnected
    case unsupportedModel(USBIdentifier)
    /// A write was attempted while read-only mode is enabled.
    case readOnlyMode
    /// The command isn't implemented/verified for this model (the v1 default for
    /// all control writes — the on-device control protocol is undocumented).
    case commandUnsupported(String)
    /// An experimental command was attempted without explicit confirmation.
    case experimentalNotConfirmed
    case permissionDenied
    case io(String)

    var errorDescription: String? {
        switch self {
        case .notConnected:
            return "No XREAL glasses are connected."
        case let .unsupportedModel(id):
            return "Connected device \(id) isn't a model DeskControl can control."
        case .readOnlyMode:
            return "DeskControl is in read-only mode. Turn it off in Advanced to send changes."
        case let .commandUnsupported(name):
            return "The “\(name)” command isn't available for this model yet. The on-device control protocol is undocumented, so writes are experimental."
        case .experimentalNotConfirmed:
            return "This is an experimental command and needs explicit confirmation before it runs."
        case .permissionDenied:
            return "macOS denied access to the device. Check Privacy & Security settings."
        case let .io(message):
            return "Device communication error: \(message)"
        }
    }
}
