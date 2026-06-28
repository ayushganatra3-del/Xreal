import SwiftUI
import AppKit

/// Entry point for the menu-bar popover (shown inside a
/// `.menuBarExtraStyle(.window)` `MenuBarExtra`). A compact, ~320pt-wide panel
/// that surfaces connection status, glance values, quick controls, profile
/// switching, and a footer with Settings / Set Up / Quit.
struct MenuBarRootView: View {
    @EnvironmentObject var device: DeviceManager
    @EnvironmentObject var profiles: ProfileManager
    @EnvironmentObject var preferences: PreferencesStore

    @Environment(\.openWindow) private var openWindow

    private let panelWidth: CGFloat = 320

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            MenuBarStatusHeader()

            if device.isReadOnly {
                CalloutBanner(
                    kind: .warning,
                    message: "Read-only mode is on — changes are saved locally but won't reach the glasses."
                )
            }

            MenuBarQuickControls()

            sectionLabel("Profiles")
            MenuBarProfileList()

            Divider()

            footer
        }
        .padding(14)
        .frame(width: panelWidth, alignment: .leading)
    }

    // MARK: - Footer

    private var footer: some View {
        HStack(spacing: 8) {
            SettingsLink {
                Label("Settings…", systemImage: "gearshape")
            }
            .buttonStyle(.bordered)

            Button {
                openWindow(id: AppWindowID.setup)
                NSApp.activate(ignoringOtherApps: true)
            } label: {
                Label("Set Up…", systemImage: "wand.and.stars")
            }
            .buttonStyle(.bordered)

            Spacer(minLength: 8)

            Button("Quit") {
                NSApp.terminate(nil)
            }
            .buttonStyle(.bordered)
        }
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.secondary)
    }
}

#if DEBUG
#Preview {
    MenuBarRootView()
        .withAppEnvironment(.preview())
}
#endif
