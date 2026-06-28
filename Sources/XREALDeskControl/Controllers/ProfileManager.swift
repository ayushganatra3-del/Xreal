import Foundation
import Combine

/// Owns the list of profiles, applies them via `DeviceManager`, and tracks which
/// profile (if any) currently matches the live settings.
@MainActor
final class ProfileManager: ObservableObject {
    @Published private(set) var profiles: [Profile]
    @Published private(set) var activeProfileID: UUID?

    private let store: SettingsStore
    private unowned let device: DeviceManager
    private let log: AppLog
    private var cancellables: Set<AnyCancellable> = []
    /// The settings we last pushed via `apply`; used to detect manual divergence.
    private var lastAppliedSettings: DisplaySettings?

    init(store: SettingsStore, device: DeviceManager, log: AppLog) {
        self.store = store
        self.device = device
        self.log = log
        self.profiles = store.loadProfiles() ?? Profile.builtIns
        observeSettings()
    }

    // MARK: - Derived

    var builtInProfiles: [Profile] { profiles.filter(\.isBuiltIn) }
    var customProfiles: [Profile] { profiles.filter { !$0.isBuiltIn } }
    var activeProfile: Profile? { profiles.first { $0.id == activeProfileID } }

    // MARK: - Apply

    func apply(_ profile: Profile) {
        device.apply(profile.settings)
        lastAppliedSettings = device.settings
        activeProfileID = profile.id
        log.info("Applied profile “\(profile.name)”.")
    }

    func apply(id: UUID) {
        guard let profile = profiles.first(where: { $0.id == id }) else { return }
        apply(profile)
    }

    // MARK: - CRUD

    func add(_ profile: Profile) {
        profiles.append(profile)
        persist()
    }

    func update(_ profile: Profile) {
        guard let index = profiles.firstIndex(where: { $0.id == profile.id }) else { return }
        profiles[index] = profile
        persist()
    }

    /// Deletes a custom profile. Built-ins cannot be deleted (use `resetBuiltIns`).
    func delete(_ profile: Profile) {
        guard !profile.isBuiltIn else { return }
        profiles.removeAll { $0.id == profile.id }
        if activeProfileID == profile.id { activeProfileID = nil }
        persist()
    }

    @discardableResult
    func duplicate(_ profile: Profile) -> Profile {
        let copy = Profile(
            name: "\(profile.name) Copy",
            symbolName: profile.symbolName,
            isBuiltIn: false,
            settings: profile.settings
        )
        add(copy)
        return copy
    }

    /// Creates a new custom profile from the current live settings.
    @discardableResult
    func saveCurrentAsProfile(name: String, symbolName: String = "slider.horizontal.3") -> Profile {
        let profile = Profile(name: name, symbolName: symbolName, isBuiltIn: false, settings: device.settings)
        add(profile)
        return profile
    }

    /// Restores the built-in profiles to their shipped defaults, leaving custom
    /// profiles untouched.
    func resetBuiltIns() {
        let defaultsByID = Dictionary(uniqueKeysWithValues: Profile.builtIns.map { ($0.id, $0) })
        profiles = profiles.map { defaultsByID[$0.id] ?? $0 }
        // Re-add any built-in that had been removed from storage.
        for builtIn in Profile.builtIns where !profiles.contains(where: { $0.id == builtIn.id }) {
            profiles.append(builtIn)
        }
        persist()
        log.info("Reset built-in profiles to defaults.")
    }

    // MARK: - Internals

    private func persist() {
        store.saveProfiles(profiles)
    }

    private func observeSettings() {
        device.$settings
            .dropFirst()
            .sink { [weak self] newSettings in
                guard let self else { return }
                if let applied = self.lastAppliedSettings, newSettings != applied {
                    self.activeProfileID = nil
                    self.lastAppliedSettings = nil
                }
            }
            .store(in: &cancellables)
    }
}
