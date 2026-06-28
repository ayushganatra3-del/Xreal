import Foundation
import Combine

/// Identifiers for SwiftUI windows opened by id.
enum AppWindowID {
    static let setup = "setup"
}

/// Owns and wires together every long-lived controller, and injects them into
/// the view tree. Built once by `@main` via `.live()`.
@MainActor
final class AppEnvironment: ObservableObject {
    let log: AppLog
    let store: SettingsStore
    let preferences: PreferencesStore
    let device: DeviceManager
    let profiles: ProfileManager
    let shortcuts: ShortcutManager

    private var cancellables: Set<AnyCancellable> = []

    init(
        log: AppLog,
        store: SettingsStore,
        preferences: PreferencesStore,
        device: DeviceManager,
        profiles: ProfileManager,
        shortcuts: ShortcutManager
    ) {
        self.log = log
        self.store = store
        self.preferences = preferences
        self.device = device
        self.profiles = profiles
        self.shortcuts = shortcuts
    }

    /// Production wiring with real hardware discovery.
    static func live() -> AppEnvironment {
        let log = AppLog()
        let store = SettingsStore()
        let preferences = PreferencesStore(store: store)

        let discovery: DeviceDiscovering
        #if canImport(IOKit)
        discovery = DeviceDiscovery()
        #else
        discovery = MockDeviceDiscovery()
        #endif

        let device = DeviceManager(
            discovery: discovery,
            log: log,
            initialSettings: store.loadLastSettings() ?? .default
        )
        let profiles = ProfileManager(store: store, device: device, log: log)
        let shortcuts = ShortcutManager(device: device, profiles: profiles, store: store, log: log)

        return AppEnvironment(
            log: log,
            store: store,
            preferences: preferences,
            device: device,
            profiles: profiles,
            shortcuts: shortcuts
        )
    }

    /// Begin scanning and persist desired-settings changes.
    func start() {
        device.$settings
            .dropFirst()
            .debounce(for: .milliseconds(300), scheduler: RunLoop.main)
            .sink { [store] settings in store.saveLastSettings(settings) }
            .store(in: &cancellables)
        device.start()
        log.info("XREAL DeskControl started.")
    }
}

#if DEBUG
extension AppEnvironment {
    /// A preview/test environment with a mock, pre-connected device.
    static func preview(model: XREALModel = .onePro, connected: Bool = true) -> AppEnvironment {
        let log = AppLog()
        let store = SettingsStore(defaults: UserDefaults(suiteName: "preview.\(UUID().uuidString)")!)
        let preferences = PreferencesStore(store: store)
        let discovery = MockDeviceDiscovery()
        let device = DeviceManager(discovery: discovery, log: log)
        let profiles = ProfileManager(store: store, device: device, log: log)
        let shortcuts = ShortcutManager(device: device, profiles: profiles, store: store, log: log)
        let env = AppEnvironment(log: log, store: store, preferences: preferences, device: device, profiles: profiles, shortcuts: shortcuts)
        device.start()
        if connected {
            discovery.simulateConnect(MockHIDTransport(info: .sample(model)))
        }
        return env
    }
}
#endif
