import SwiftUI
import AppKit

@main
struct XREALDeskControlApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var environment = AppEnvironment.live()

    var body: some Scene {
        MenuBarExtra {
            MenuBarRootView()
                .withAppEnvironment(environment)
        } label: {
            MenuBarLabel()
                .environmentObject(environment)
                .environmentObject(environment.device)
                .environmentObject(environment.preferences)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsRootView()
                .withAppEnvironment(environment)
                .frame(width: 640, height: 520)
        }

        Window("Set Up XREAL DeskControl", id: AppWindowID.setup) {
            SetupWizardView()
                .withAppEnvironment(environment)
        }
        .windowResizability(.contentSize)
        .defaultPosition(.center)
    }
}

/// Minimal delegate: keep the app as a menu-bar accessory (no Dock icon).
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }
}

/// The status-bar item: glasses icon plus optional live brightness, and the
/// one-time trigger that boots the environment and opens first-run setup.
struct MenuBarLabel: View {
    @EnvironmentObject private var environment: AppEnvironment
    @EnvironmentObject private var device: DeviceManager
    @EnvironmentObject private var preferences: PreferencesStore
    @Environment(\.openWindow) private var openWindow
    @State private var didBootstrap = false

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: device.connectionState.symbolName)
            if preferences.showMenuBarValues, device.isConnected, device.capabilities.supportsBrightness {
                Text(device.capabilities.brightnessPercent(device.settings.brightness))
            }
        }
        .onAppear(perform: bootstrap)
    }

    private func bootstrap() {
        guard !didBootstrap else { return }
        didBootstrap = true
        environment.start()
        if !preferences.hasCompletedSetup {
            openWindow(id: AppWindowID.setup)
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}

extension View {
    /// Injects every controller the views expect as environment objects.
    func withAppEnvironment(_ environment: AppEnvironment) -> some View {
        self
            .environmentObject(environment)
            .environmentObject(environment.device)
            .environmentObject(environment.profiles)
            .environmentObject(environment.shortcuts)
            .environmentObject(environment.preferences)
            .environmentObject(environment.log)
    }
}
