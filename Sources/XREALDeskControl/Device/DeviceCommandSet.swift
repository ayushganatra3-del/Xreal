import Foundation

/// Translates high-level `DeviceCommand`s into raw `HIDFrame`s for a model.
///
/// This is the seam where a verified control protocol would live. It is kept
/// deliberately separate from the transport and UI so that adding real command
/// encoding is a localized change that touches nothing else.
protocol DeviceCommandSet: Sendable {
    /// Short identifier for diagnostics/logs.
    var name: String { get }

    /// Frames that carry out `command` on `model`, or throws
    /// `DeviceError.commandUnsupported` if this set can't express it.
    func frames(for command: DeviceCommand, model: XREALModel) throws -> [HIDFrame]

    /// Whether `command` can be encoded at all (used to disable/annotate UI).
    func canEncode(_ command: DeviceCommand, model: XREALModel) -> Bool
}

/// The v1 default for every model.
///
/// XREAL's on-device control protocol (brightness, tint, screen geometry, modes)
/// is not publicly documented. Rather than guess byte sequences — which risks
/// putting the glasses into an unintended state — this command set encodes
/// nothing and reports every control write as unsupported. The app therefore
/// behaves as a complete, safe control *surface*: it tracks and persists desired
/// settings and profiles, but performs no hidden writes to the hardware.
///
/// When a verified protocol exists, implement `DeviceCommandSet` (e.g.
/// `XREALOneCommandSet`) and return it from `DeviceManager`'s command-set
/// provider. Nothing else needs to change.
struct ReadOnlyCommandSet: DeviceCommandSet {
    let name = "read-only"

    func frames(for command: DeviceCommand, model: XREALModel) throws -> [HIDFrame] {
        throw DeviceError.commandUnsupported(command.displayName)
    }

    func canEncode(_ command: DeviceCommand, model: XREALModel) -> Bool {
        false
    }
}
