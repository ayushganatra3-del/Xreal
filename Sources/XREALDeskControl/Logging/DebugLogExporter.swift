import Foundation

/// Builds a shareable debug report (system info + device facts + settings + log)
/// for the Advanced tab's "Export debug logs" action.
///
/// The report contains only local diagnostic data. It does not include any
/// credentials and performs no network access.
@MainActor
enum DebugLogExporter {
    static func makeReport(
        log: AppLog,
        connectionState: ConnectionState,
        settings: DisplaySettings,
        isReadOnly: Bool
    ) -> String {
        var lines: [String] = []
        lines.append("XREAL DeskControl — Debug Report")
        lines.append("Generated: \(ISO8601DateFormatter().string(from: Date()))")
        lines.append("")

        lines.append("== App ==")
        let info = Bundle.main.infoDictionary
        lines.append("Version: \(info?["CFBundleShortVersionString"] as? String ?? "?") (\(info?["CFBundleVersion"] as? String ?? "?"))")
        lines.append("macOS: \(ProcessInfo.processInfo.operatingSystemVersionString)")
        lines.append("Read-only mode: \(isReadOnly ? "ON" : "OFF")")
        lines.append("")

        lines.append("== Connection ==")
        switch connectionState {
        case .disconnected:
            lines.append("State: disconnected")
        case .scanning:
            lines.append("State: scanning")
        case let .unsupported(id):
            lines.append("State: unsupported device \(id)")
        case let .error(message):
            lines.append("State: error — \(message)")
        case let .connected(device):
            lines.append("State: connected")
            lines.append("Model: \(device.displayName) (\(device.supportTier.label))")
            lines.append("USB: \(device.usbIdentifier)")
            lines.append("Firmware: \(device.firmwareVersion ?? "unknown (read-only)")")
            lines.append("Serial: \(device.serialNumber ?? "—")")
            lines.append("Raw attributes:")
            for key in device.rawAttributes.keys.sorted() {
                lines.append("  \(key): \(device.rawAttributes[key] ?? "")")
            }
        }
        lines.append("")

        lines.append("== Desired settings ==")
        lines.append("Brightness level: \(settings.brightness)")
        lines.append("Tint: \(settings.tint.displayName)")
        lines.append("Screen size: \(Int(settings.screenSizeInches))\"")
        lines.append("Screen distance: \(String(format: "%.1f", settings.screenDistanceMeters)) m")
        lines.append("Position: h=\(String(format: "%.2f", settings.position.horizontal)) v=\(String(format: "%.2f", settings.position.vertical))")
        lines.append("Mode: \(settings.primaryMode.displayName)")
        lines.append("")

        lines.append("== Log (\(log.entries.count) entries) ==")
        lines.append(log.formattedDump())
        lines.append("")
        return lines.joined(separator: "\n")
    }

    /// Writes the report to a file and returns its URL. Defaults to a uniquely
    /// named file in the temporary directory; pass `to:` to write elsewhere
    /// (e.g. a location chosen via NSSavePanel).
    @discardableResult
    static func write(
        log: AppLog,
        connectionState: ConnectionState,
        settings: DisplaySettings,
        isReadOnly: Bool,
        to url: URL? = nil
    ) throws -> URL {
        let report = makeReport(log: log, connectionState: connectionState, settings: settings, isReadOnly: isReadOnly)
        let destination = url ?? FileManager.default.temporaryDirectory
            .appendingPathComponent("XREALDeskControl-\(Int(Date().timeIntervalSince1970)).deskcontrol-log.txt")
        try report.data(using: .utf8)?.write(to: destination, options: .atomic)
        return destination
    }
}
