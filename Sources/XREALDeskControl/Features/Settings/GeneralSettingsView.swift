import SwiftUI
import AppKit

/// The General settings pane: app-level preferences plus a way to re-run the
/// first-run setup wizard.
struct GeneralSettingsView: View {
    @EnvironmentObject var preferences: PreferencesStore
    @Environment(\.openWindow) var openWindow

    var body: some View {
        Form {
            Section {
                Toggle("Launch at login", isOn: $preferences.launchAtLogin)
                Toggle("Show values in the menu bar", isOn: $preferences.showMenuBarValues)
                Toggle("Confirm before experimental commands", isOn: $preferences.confirmExperimental)
            }

            Section {
                Button("Run Setup Again") {
                    preferences.hasCompletedSetup = false
                    openWindow(id: AppWindowID.setup)
                }
            } footer: {
                Text("DeskControl always starts in read-only mode — your changes are saved locally and never written to the glasses until you opt in on the Advanced tab.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

#if DEBUG
#Preview {
    GeneralSettingsView()
        .withAppEnvironment(.preview())
        .frame(width: 520, height: 420)
}
#endif
