import SwiftUI
import AppKit

/// Compact connection header for the menu-bar popover: a colored status icon,
/// the device/connection label, and (when connected) a support-tier pill plus
/// a short contextual note when the device is unsupported or absent.
struct MenuBarStatusHeader: View {
    @EnvironmentObject private var device: DeviceManager

    private var state: ConnectionState { device.connectionState }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: state.symbolName)
                    .font(.title3)
                    .foregroundStyle(state.indicatorColor)
                    .frame(width: 22)

                VStack(alignment: .leading, spacing: 1) {
                    Text(state.shortLabel)
                        .font(.headline)
                        .lineLimit(1)
                    if let info = state.deviceInfo, let manufacturer = manufacturerLine(info) {
                        Text(manufacturer)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 8)

                if let info = state.deviceInfo {
                    StatusPill(
                        text: info.supportTier.label,
                        color: info.supportTier.color,
                        systemImage: "checkmark.seal"
                    )
                }
            }

            if let note = contextNote {
                Text(note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func manufacturerLine(_ info: DeviceInfo) -> String? {
        info.manufacturer.isEmpty ? nil : info.manufacturer
    }

    /// A short explanatory line for the non-connected / unsupported states.
    private var contextNote: String? {
        switch state {
        case .connected:
            return nil
        case .disconnected:
            return "Plug in your XREAL glasses to control them. Settings still apply when reconnected."
        case .scanning:
            return "Searching for glasses over USB…"
        case .unsupported:
            return "This XREAL device isn't recognized yet. Controls are shown as a planning surface only."
        case let .error(message):
            return message
        }
    }
}

#if DEBUG
#Preview {
    MenuBarStatusHeader()
        .padding()
        .frame(width: 320)
        .withAppEnvironment(.preview())
}
#endif
