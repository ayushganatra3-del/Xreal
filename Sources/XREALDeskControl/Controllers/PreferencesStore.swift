import Foundation
import ServiceManagement

/// Persisted, user-facing app preferences (distinct from per-device settings).
struct Preferences: Codable, Equatable {
    /// Whether the first-run setup wizard has been completed.
    var hasCompletedSetup: Bool
    /// Show live brightness/tint next to the menu-bar icon.
    var showMenuBarValues: Bool
    /// Require a confirmation dialog before any experimental command runs.
    var confirmExperimental: Bool
    /// Launch DeskControl at login.
    var launchAtLogin: Bool

    static let `default` = Preferences(
        hasCompletedSetup: false,
        showMenuBarValues: true,
        confirmExperimental: true,
        launchAtLogin: false
    )
}

/// Observable wrapper around `Preferences` that persists changes and reflects
/// the login-item state.
@MainActor
final class PreferencesStore: ObservableObject {
    @Published var hasCompletedSetup: Bool { didSet { persist() } }
    @Published var showMenuBarValues: Bool { didSet { persist() } }
    @Published var confirmExperimental: Bool { didSet { persist() } }
    @Published var launchAtLogin: Bool { didSet { applyLaunchAtLogin(); persist() } }

    private let store: SettingsStore
    private var isLoading = false

    init(store: SettingsStore) {
        self.store = store
        let loaded = store.loadPreferences() ?? .default
        isLoading = true
        hasCompletedSetup = loaded.hasCompletedSetup
        showMenuBarValues = loaded.showMenuBarValues
        confirmExperimental = loaded.confirmExperimental
        launchAtLogin = loaded.launchAtLogin
        isLoading = false
    }

    private var snapshot: Preferences {
        Preferences(
            hasCompletedSetup: hasCompletedSetup,
            showMenuBarValues: showMenuBarValues,
            confirmExperimental: confirmExperimental,
            launchAtLogin: launchAtLogin
        )
    }

    private func persist() {
        guard !isLoading else { return }
        store.savePreferences(snapshot)
    }

    private func applyLaunchAtLogin() {
        guard !isLoading else { return }
        #if canImport(ServiceManagement)
        do {
            if launchAtLogin {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else {
                if SMAppService.mainApp.status == .enabled {
                    try SMAppService.mainApp.unregister()
                }
            }
        } catch {
            // Non-fatal: surface nothing here; the toggle simply won't stick.
        }
        #endif
    }
}
