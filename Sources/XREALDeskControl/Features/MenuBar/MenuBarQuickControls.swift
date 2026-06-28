import SwiftUI
import AppKit

/// At-a-glance values (brightness, tint, mode) plus the quick action buttons:
/// brightness −/+, cycle tint, and recenter. Controls the connected model
/// doesn't support are disabled rather than hidden, so the layout stays stable.
struct MenuBarQuickControls: View {
    @EnvironmentObject private var device: DeviceManager

    private var capabilities: DeviceCapabilities { device.capabilities }
    private var settings: DisplaySettings { device.settings }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            glanceRow
            Divider()
            actionRow
        }
    }

    // MARK: - Glance

    private var glanceRow: some View {
        VStack(spacing: 6) {
            InfoRow(
                label: "Brightness",
                value: capabilities.supportsBrightness
                    ? capabilities.brightnessPercent(settings.brightness)
                    : "—"
            )
            if capabilities.supportsTint {
                InfoRow(label: "Tint", value: settings.tint.displayName)
            }
            InfoRow(label: "Mode", value: settings.primaryMode.displayName)
        }
    }

    // MARK: - Actions

    private var actionRow: some View {
        HStack(spacing: 8) {
            quickButton(
                "Dimmer",
                systemImage: "sun.min",
                isEnabled: capabilities.supportsBrightness
            ) {
                device.adjustBrightness(by: -1)
            }

            quickButton(
                "Brighter",
                systemImage: "sun.max",
                isEnabled: capabilities.supportsBrightness
            ) {
                device.adjustBrightness(by: 1)
            }

            if capabilities.supportsTint {
                quickButton(
                    "Cycle Tint",
                    systemImage: settings.tint.symbolName,
                    isEnabled: true
                ) {
                    device.cycleTint()
                }
            }

            quickButton(
                "Recenter",
                systemImage: "scope",
                isEnabled: device.isConnected
            ) {
                device.recenter()
            }
        }
    }

    private func quickButton(
        _ title: String,
        systemImage: String,
        isEnabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: systemImage)
                    .font(.body)
                Text(title)
                    .font(.caption2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
        }
        .buttonStyle(.bordered)
        .disabled(!isEnabled)
        .help(title)
    }
}

#if DEBUG
#Preview {
    MenuBarQuickControls()
        .padding()
        .frame(width: 320)
        .withAppEnvironment(.preview())
}
#endif
