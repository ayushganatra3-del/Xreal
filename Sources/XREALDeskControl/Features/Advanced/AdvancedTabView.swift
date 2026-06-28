import SwiftUI
import AppKit

/// The Advanced tab: read-only control, raw device/USB diagnostics, deliberately
/// experimental commands, and the live in-app log with export.
///
/// Everything here is read-only-first: nothing reaches the hardware unless the
/// user explicitly disables read-only mode or confirms an experimental command.
struct AdvancedTabView: View {
    @EnvironmentObject var device: DeviceManager
    @EnvironmentObject var preferences: PreferencesStore
    @EnvironmentObject var log: AppLog

    /// Pending experimental command awaiting confirmation via the dialog.
    @State private var confirmingCommand: DeviceCommand?
    @State private var experimentalMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                readOnlySection
                rawInfoSection
                usbInfoSection
                experimentalSection
                logSection
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .confirmationDialog(
            "Run experimental command?",
            isPresented: confirmationBinding,
            titleVisibility: .visible
        ) {
            Button("Run \(confirmingCommand?.displayName ?? "command")", role: .destructive) {
                if let command = confirmingCommand {
                    runExperimental(command, confirmed: true)
                }
                confirmingCommand = nil
            }
            Button("Cancel", role: .cancel) { confirmingCommand = nil }
        } message: {
            Text("This sends an unverified, undocumented command to the glasses. In v1 it may do nothing.")
        }
    }

    // MARK: - Read-only mode

    private var readOnlySection: some View {
        SectionCard("Read-only mode", systemImage: "lock.shield") {
            VStack(alignment: .leading, spacing: 10) {
                Toggle(isOn: Binding(
                    get: { device.isReadOnly },
                    set: { device.setReadOnly($0) }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Read-only mode")
                            .font(.headline)
                        Text("When on, changes are saved locally only and never written to the glasses.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .toggleStyle(.switch)

                if !device.isReadOnly {
                    CalloutBanner(
                        kind: .danger,
                        message: "Read-only mode is OFF. DeskControl may attempt to write to your glasses using an unverified protocol."
                    )
                }
            }
        }
    }

    // MARK: - Raw device info

    @ViewBuilder
    private var rawInfoSection: some View {
        SectionCard("Raw device info", systemImage: "info.circle") {
            if let info = device.deviceInfo {
                VStack(alignment: .leading, spacing: 6) {
                    InfoRow(label: "Model", value: info.model.displayName)
                    InfoRow(label: "Support tier", value: info.supportTier.label)
                    InfoRow(label: "USB identifier", value: info.usbIdentifier.description, monospaced: true)
                    InfoRow(label: "Serial number", value: info.serialNumber ?? "—")
                    InfoRow(label: "Firmware version", value: info.firmwareVersion ?? "Unknown (read-only)")
                    InfoRow(label: "Location ID", value: info.locationID ?? "—")
                    ForEach(info.rawAttributes.keys.sorted(), id: \.self) { key in
                        InfoRow(label: key, value: info.rawAttributes[key] ?? "", monospaced: true)
                    }
                }
            } else {
                Text("No glasses connected. Connect a device to see raw USB/HID attributes.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - USB / HID info

    @ViewBuilder
    private var usbInfoSection: some View {
        SectionCard(
            "USB / HID info",
            systemImage: "cable.connector",
            footnote: "DeskControl matches the XREAL USB vendor ID \(XREALModelRegistry.vendorIDHex)."
        ) {
            if let info = device.deviceInfo {
                VStack(alignment: .leading, spacing: 6) {
                    InfoRow(label: "Vendor ID", value: info.usbIdentifier.vendorIDHex, monospaced: true)
                    InfoRow(label: "Product ID", value: info.usbIdentifier.productIDHex, monospaced: true)
                }
            } else {
                InfoRow(
                    label: "Vendor ID",
                    value: XREALModelRegistry.vendorIDHex,
                    monospaced: true
                )
            }
        }
    }

    // MARK: - Experimental controls

    private var experimentalSection: some View {
        SectionCard("Experimental controls", systemImage: "flask") {
            VStack(alignment: .leading, spacing: 10) {
                CalloutBanner(
                    kind: .warning,
                    message: "These commands are unverified and undocumented. They bypass read-only mode for a single action and may do nothing in v1."
                )

                Button {
                    sendExperimental(.recenter)
                } label: {
                    Label("Send experimental: Recenter", systemImage: "scope")
                }

                if let experimentalMessage {
                    Text(experimentalMessage)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func sendExperimental(_ command: DeviceCommand) {
        if preferences.confirmExperimental {
            confirmingCommand = command
        } else {
            runExperimental(command, confirmed: true)
        }
    }

    private func runExperimental(_ command: DeviceCommand, confirmed: Bool) {
        let outcome = device.runExperimental(command, confirmed: confirmed)
        experimentalMessage = outcome.message
    }

    private var confirmationBinding: Binding<Bool> {
        Binding(
            get: { confirmingCommand != nil },
            set: { if !$0 { confirmingCommand = nil } }
        )
    }

    // MARK: - Live log

    /// Last ~200 entries, newest at the bottom (matches the natural append order
    /// and the plain-text export).
    private var recentEntries: [AppLog.Entry] {
        let entries = log.entries
        return entries.count > 200 ? Array(entries.suffix(200)) : entries
    }

    private var logSection: some View {
        SectionCard(
            "Live log",
            systemImage: "text.alignleft",
            footnote: "Showing the most recent \(recentEntries.count) of \(log.entries.count) entries, newest at the bottom."
        ) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Button("Clear") { log.clear() }
                    Button("Export Debug Logs…") { exportLogs() }
                    Spacer()
                }

                if recentEntries.isEmpty {
                    Text("No log entries yet.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                } else {
                    VStack(alignment: .leading, spacing: 3) {
                        ForEach(recentEntries) { entry in
                            logRow(entry)
                        }
                    }
                }
            }
        }
    }

    private func logRow(_ entry: AppLog.Entry) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: entry.level.symbolName)
                .foregroundStyle(color(for: entry.level))
                .frame(width: 16)
            Text(entry.message)
                .font(.caption.monospaced())
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    private func color(for level: AppLog.Level) -> Color {
        switch level {
        case .debug: return .secondary
        case .info:  return .blue
        case .warn:  return .orange
        case .error: return .red
        }
    }

    private func exportLogs() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "XREALDeskControl.log.txt"
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try DebugLogExporter.write(
                log: log,
                connectionState: device.connectionState,
                settings: device.settings,
                isReadOnly: device.isReadOnly,
                to: url
            )
            log.info("Exported debug logs to \(url.lastPathComponent).")
        } catch {
            log.error("Failed to export debug logs: \(error.localizedDescription)")
        }
    }
}

private extension XREALModelRegistry {
    /// Hex form of the matched vendor ID, for display only.
    static var vendorIDHex: String { String(format: "0x%04x", vendorID) }
}

#if DEBUG
#Preview {
    AdvancedTabView()
        .withAppEnvironment(.preview())
        .frame(width: 620, height: 700)
}
#endif
