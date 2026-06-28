import Foundation

/// Current state of the glasses connection, as published by `DeviceManager`.
enum ConnectionState: Equatable, Sendable {
    case disconnected
    case scanning
    case connected(DeviceInfo)
    /// An XREAL device is present but its product ID isn't recognized.
    case unsupported(USBIdentifier)
    case error(String)

    var isConnected: Bool {
        if case .connected = self { return true }
        return false
    }

    var deviceInfo: DeviceInfo? {
        if case let .connected(info) = self { return info }
        return nil
    }

    /// Compact label for the menu-bar header.
    var shortLabel: String {
        switch self {
        case .disconnected:        return "Not connected"
        case .scanning:            return "Looking for glasses…"
        case let .connected(info): return info.displayName
        case .unsupported:         return "Unsupported device"
        case .error:               return "Connection error"
        }
    }

    /// SF Symbol for the status indicator.
    var symbolName: String {
        switch self {
        case .disconnected: return "eyeglasses"
        case .scanning:     return "dot.radiowaves.left.and.right"
        case .connected:    return "eyeglasses"
        case .unsupported:  return "exclamationmark.triangle"
        case .error:        return "xmark.octagon"
        }
    }
}
