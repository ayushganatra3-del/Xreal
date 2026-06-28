import XCTest
import AppKit
@testable import XREALDeskControl

final class SettingsStoreTests: XCTestCase {

    private func makeStore() -> SettingsStore {
        let defaults = UserDefaults(suiteName: "test.\(UUID().uuidString)")!
        return SettingsStore(defaults: defaults)
    }

    func testProfilesRoundTrip() {
        let store = makeStore()
        XCTAssertNil(store.loadProfiles())

        let custom = Profile(name: "Custom", symbolName: "star", settings: DisplaySettings(brightness: 3))
        let profiles = Profile.builtIns + [custom]
        store.saveProfiles(profiles)

        let loaded = store.loadProfiles()
        XCTAssertEqual(loaded, profiles)
        XCTAssertEqual(loaded?.count, 6)
        XCTAssertEqual(loaded?.last?.name, "Custom")
    }

    func testLastSettingsRoundTrip() {
        let store = makeStore()
        XCTAssertNil(store.loadLastSettings())

        let settings = DisplaySettings(
            brightness: 6,
            tint: .theatre,
            screenSizeInches: 140,
            screenDistanceMeters: 5,
            position: ScreenPosition(horizontal: 0.3, vertical: -0.2),
            anchored: true,
            sideViewEnabled: false,
            ultrawideEnabled: true
        )
        store.saveLastSettings(settings)
        XCTAssertEqual(store.loadLastSettings(), settings)
    }

    func testShortcutsRoundTripKeysSurvive() {
        let store = makeStore()
        XCTAssertNil(store.loadShortcuts())

        let shortcuts: [ShortcutAction: KeyCombo] = [
            .cycleTint: KeyCombo(keyCode: 0x11, modifiers: [.control, .option], keyLabel: "T"),
            .recenter: KeyCombo(keyCode: 0x0F, modifiers: [.command], keyLabel: "R"),
        ]
        store.saveShortcuts(shortcuts)

        let loaded = store.loadShortcuts()
        XCTAssertEqual(loaded?.count, 2)
        XCTAssertEqual(loaded?[.cycleTint], shortcuts[.cycleTint])
        XCTAssertEqual(loaded?[.recenter], shortcuts[.recenter])
    }

    func testPreferencesRoundTrip() {
        let store = makeStore()
        XCTAssertNil(store.loadPreferences())

        let prefs = Preferences(
            hasCompletedSetup: true,
            showMenuBarValues: false,
            confirmExperimental: false,
            launchAtLogin: true
        )
        store.savePreferences(prefs)
        XCTAssertEqual(store.loadPreferences(), prefs)
    }
}
