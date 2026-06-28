import Foundation

/// A single raw HID report to be written to the device.
///
/// Control commands are translated into one or more `HIDFrame`s by a
/// `DeviceCommandSet`. In v1 no command set produces frames for control writes
/// (the on-device protocol is undocumented) — frames exist so the transport and
/// safety layers are complete and ready for a future, verified command set.
struct HIDFrame: Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        case feature
        case output
    }

    var kind: Kind
    var reportID: UInt8
    var payload: Data

    init(kind: Kind, reportID: UInt8, payload: Data) {
        self.kind = kind
        self.reportID = reportID
        self.payload = payload
    }

    /// Hex preview for logs, e.g. `feature#02: 01 ff 00`.
    var debugDescription: String {
        let hex = payload.map { String(format: "%02x", $0) }.joined(separator: " ")
        return "\(kind == .feature ? "feature" : "output")#\(String(format: "%02x", reportID)): \(hex)"
    }
}
