import XCTest
@testable import XREALDeskControl

@MainActor
final class ProfileManagerTests: XCTestCase {

    private func makeManager(
        _ model: XREALModel = .onePro
    ) -> (profiles: ProfileManager, device: DeviceManager) {
        let log = AppLog()
        let discovery = MockDeviceDiscovery()
        let device = DeviceManager(discovery: discovery, log: log)
        let store = SettingsStore(defaults: UserDefaults(suiteName: "test.\(UUID().uuidString)")!)
        device.start()
        discovery.simulateConnect(MockHIDTransport(info: .sample(model)))
        let profiles = ProfileManager(store: store, device: device, log: log)
        return (profiles, device)
    }

    func testApplySetsActiveProfileID() {
        let (manager, _) = makeManager()
        manager.apply(Profile.coding)
        XCTAssertEqual(manager.activeProfileID, Profile.coding.id)
        XCTAssertEqual(manager.activeProfile?.id, Profile.coding.id)
    }

    func testManualDivergenceClearsActiveProfile() {
        let (manager, device) = makeManager()
        manager.apply(Profile.coding)
        XCTAssertEqual(manager.activeProfileID, Profile.coding.id)

        // Pick a brightness different from the applied profile's clamped value.
        let applied = device.settings.brightness
        let different = applied == 0 ? 1 : 0
        device.setBrightness(different)

        XCTAssertNil(manager.activeProfileID)
    }

    func testDuplicateAddsNonBuiltInCopy() {
        let (manager, _) = makeManager()
        let before = manager.profiles.count
        let copy = manager.duplicate(Profile.coding)

        XCTAssertEqual(manager.profiles.count, before + 1)
        XCTAssertFalse(copy.isBuiltIn)
        XCTAssertNotEqual(copy.id, Profile.coding.id)
        XCTAssertTrue(manager.customProfiles.contains(where: { $0.id == copy.id }))
        XCTAssertEqual(copy.settings, Profile.coding.settings)
    }

    func testDeleteRemovesCustomProfile() {
        let (manager, _) = makeManager()
        let copy = manager.duplicate(Profile.coding)
        let count = manager.profiles.count
        manager.delete(copy)
        XCTAssertEqual(manager.profiles.count, count - 1)
        XCTAssertFalse(manager.profiles.contains(where: { $0.id == copy.id }))
    }

    func testDeleteIgnoresBuiltIn() {
        let (manager, _) = makeManager()
        let count = manager.profiles.count
        manager.delete(Profile.coding)
        XCTAssertEqual(manager.profiles.count, count)
        XCTAssertTrue(manager.profiles.contains(where: { $0.id == Profile.coding.id }))
    }

    func testResetBuiltInsKeepsFiveBuiltIns() {
        let (manager, _) = makeManager()
        // Mutate a built-in, add a custom, then reset.
        var mutated = Profile.coding
        mutated.name = "Hacked"
        manager.update(mutated)
        _ = manager.duplicate(Profile.movie)

        manager.resetBuiltIns()

        XCTAssertEqual(manager.builtInProfiles.count, 5)
        // Built-in restored to shipped default.
        XCTAssertEqual(manager.profiles.first(where: { $0.id == Profile.coding.id })?.name, Profile.coding.name)
        // Custom profile preserved.
        XCTAssertEqual(manager.customProfiles.count, 1)
    }
}
