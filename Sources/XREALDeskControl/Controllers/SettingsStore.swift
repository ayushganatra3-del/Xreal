import Foundation

/// JSON-over-`UserDefaults` persistence for profiles, the last desired settings,
/// keyboard shortcuts, and app preferences.
///
/// Injectable `UserDefaults` keeps it unit-testable with a throwaway suite.
/// Note: read-only mode is deliberately *not* persisted — it always starts on.
final class SettingsStore {
    private enum Key {
        static let profiles = "deskcontrol.profiles.v1"
        static let lastSettings = "deskcontrol.lastSettings.v1"
        static let shortcuts = "deskcontrol.shortcuts.v1"
        static let preferences = "deskcontrol.preferences.v1"
    }

    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    // MARK: - Generic helpers

    private func decode<T: Decodable>(_ key: String, as type: T.Type = T.self) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? decoder.decode(T.self, from: data)
    }

    private func encode<T: Encodable>(_ value: T, forKey key: String) {
        guard let data = try? encoder.encode(value) else { return }
        defaults.set(data, forKey: key)
    }

    // MARK: - Profiles

    func loadProfiles() -> [Profile]? { decode(Key.profiles) }
    func saveProfiles(_ profiles: [Profile]) { encode(profiles, forKey: Key.profiles) }

    // MARK: - Last desired settings

    func loadLastSettings() -> DisplaySettings? { decode(Key.lastSettings) }
    func saveLastSettings(_ settings: DisplaySettings) { encode(settings, forKey: Key.lastSettings) }

    // MARK: - Shortcuts

    func loadShortcuts() -> [ShortcutAction: KeyCombo]? {
        guard let raw: [String: KeyCombo] = decode(Key.shortcuts) else { return nil }
        var result: [ShortcutAction: KeyCombo] = [:]
        for (key, combo) in raw {
            if let action = ShortcutAction(rawValue: key) { result[action] = combo }
        }
        return result
    }

    func saveShortcuts(_ shortcuts: [ShortcutAction: KeyCombo]) {
        let raw = Dictionary(uniqueKeysWithValues: shortcuts.map { ($0.key.rawValue, $0.value) })
        encode(raw, forKey: Key.shortcuts)
    }

    // MARK: - Preferences

    func loadPreferences() -> Preferences? { decode(Key.preferences) }
    func savePreferences(_ preferences: Preferences) { encode(preferences, forKey: Key.preferences) }
}
