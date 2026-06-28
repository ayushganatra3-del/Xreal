import Foundation
import Combine

/// Binds `ShortcutAction`s to global hotkeys and performs them against the
/// device/profile controllers.
@MainActor
final class ShortcutManager: ObservableObject {
    @Published private(set) var bindings: [ShortcutAction: KeyCombo]
    @Published var isEnabled: Bool {
        didSet { reregisterAll() }
    }

    private let center = HotKeyCenter()
    private unowned let device: DeviceManager
    private unowned let profiles: ProfileManager
    private let store: SettingsStore
    private let log: AppLog
    /// Settings stashed when entering Movie mode, restored on toggle-off.
    private var preMovieSettings: DisplaySettings?

    init(device: DeviceManager, profiles: ProfileManager, store: SettingsStore, log: AppLog) {
        self.device = device
        self.profiles = profiles
        self.store = store
        self.log = log

        if let stored = store.loadShortcuts() {
            self.bindings = stored
        } else {
            // First run: seed defaults and persist so future edits/removals stick.
            var defaults: [ShortcutAction: KeyCombo] = [:]
            for action in ShortcutAction.allCases { defaults[action] = action.defaultCombo }
            self.bindings = defaults
            store.saveShortcuts(defaults)
        }
        self.isEnabled = true
        reregisterAll()
    }

    func binding(for action: ShortcutAction) -> KeyCombo? { bindings[action] }

    /// Set (or clear, with `nil`) the hotkey for an action.
    func setBinding(_ combo: KeyCombo?, for action: ShortcutAction) {
        bindings[action] = combo
        store.saveShortcuts(bindings)
        reregisterAll()
    }

    func resetToDefaults() {
        var defaults: [ShortcutAction: KeyCombo] = [:]
        for action in ShortcutAction.allCases { defaults[action] = action.defaultCombo }
        bindings = defaults
        store.saveShortcuts(bindings)
        reregisterAll()
        log.info("Reset keyboard shortcuts to defaults.")
    }

    // MARK: - Registration

    private func reregisterAll() {
        center.unregisterAll()
        guard isEnabled else { return }
        for action in ShortcutAction.allCases {
            guard let combo = bindings[action] else { continue }
            let registered = center.register(keyCode: combo.keyCode, carbonModifiers: combo.carbonModifiers) { [weak self] in
                Task { @MainActor in self?.perform(action) }
            }
            if registered == nil {
                log.warn("Couldn't register \(combo.displayString) for \(action.title) — it may be in use by another app.")
            }
        }
    }

    // MARK: - Actions

    private func perform(_ action: ShortcutAction) {
        log.debug("Shortcut: \(action.title)")
        switch action {
        case .increaseBrightness:
            device.adjustBrightness(by: 1)
        case .decreaseBrightness:
            device.adjustBrightness(by: -1)
        case .cycleTint:
            device.cycleTint()
        case .recenter:
            device.recenter()
        case .toggleTransparency:
            let next: TintLevel = device.settings.tint == .clear ? .theatre : .clear
            device.setTint(next)
        case .toggleMovieMode:
            toggleMovieMode()
        }
    }

    private func toggleMovieMode() {
        if profiles.activeProfileID == Profile.movie.id {
            if let previous = preMovieSettings {
                device.apply(previous)
            }
            preMovieSettings = nil
        } else {
            preMovieSettings = device.settings
            profiles.apply(Profile.movie)
        }
    }
}
