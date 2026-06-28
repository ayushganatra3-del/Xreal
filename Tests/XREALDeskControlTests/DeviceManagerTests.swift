import XCTest
@testable import XREALDeskControl

@MainActor
final class DeviceManagerTests: XCTestCase {

    /// Builds a started DeviceManager with a connected mock transport for `model`.
    /// Returns the manager, the discovery, and the transport for further driving.
    private func makeConnected(
        _ model: XREALModel = .onePro
    ) -> (device: DeviceManager, discovery: MockDeviceDiscovery, transport: MockHIDTransport) {
        let log = AppLog()
        let discovery = MockDeviceDiscovery()
        let device = DeviceManager(discovery: discovery, log: log)
        let transport = MockHIDTransport(info: .sample(model))
        device.start()
        discovery.simulateConnect(transport)
        return (device, discovery, transport)
    }

    func testConnectionEstablished() {
        let (device, _, _) = makeConnected(.onePro)
        XCTAssertTrue(device.connectionState.isConnected)
        XCTAssertTrue(device.isConnected)
        XCTAssertEqual(device.deviceInfo?.model, .onePro)
    }

    func testSettingsClampedOnConnect() {
        let log = AppLog()
        let discovery = MockDeviceDiscovery()
        // Give the manager an out-of-range starting state for an Air device.
        let initial = DisplaySettings(
            tint: .theatre,
            screenSizeInches: 999,
            anchored: true,
            sideViewEnabled: true,
            ultrawideEnabled: true
        )
        let device = DeviceManager(discovery: discovery, log: log, initialSettings: initial)
        device.start()
        discovery.simulateConnect(MockHIDTransport(info: .sample(.air)))

        XCTAssertEqual(device.settings, initial.clamped(to: XREALModel.air.capabilities))
        XCTAssertFalse(device.settings.anchored)
        XCTAssertFalse(device.settings.sideViewEnabled)
        XCTAssertFalse(device.settings.ultrawideEnabled)
        XCTAssertEqual(device.settings.tint, .clear)
    }

    func testReadOnlyDefaultsOnAndSkipsHardware() {
        let (device, _, transport) = makeConnected(.onePro)
        XCTAssertTrue(device.isReadOnly)

        device.setBrightness(2)

        XCTAssertTrue(transport.sentFrames.isEmpty)
        XCTAssertEqual(device.lastOutcome?.didReachHardware, false)
        guard case .skippedReadOnly = device.lastOutcome else {
            return XCTFail("Expected .skippedReadOnly, got \(String(describing: device.lastOutcome))")
        }
        // Local desired state still updated.
        XCTAssertEqual(device.settings.brightness, 2)
    }

    func testReadOnlyOffStillEmitsNoFramesAndReportsUnsupported() {
        let (device, _, transport) = makeConnected(.onePro)
        device.setReadOnly(false)
        XCTAssertFalse(device.isReadOnly)

        device.setBrightness(3)

        // ReadOnlyCommandSet emits no frames; outcome is .unsupported.
        XCTAssertTrue(transport.sentFrames.isEmpty)
        XCTAssertEqual(device.lastOutcome?.didReachHardware, false)
        guard case .unsupported = device.lastOutcome else {
            return XCTFail("Expected .unsupported, got \(String(describing: device.lastOutcome))")
        }
    }

    func testAdjustBrightnessChangesSettings() {
        let (device, _, _) = makeConnected(.onePro)
        device.setBrightness(4)
        device.adjustBrightness(by: 2)
        XCTAssertEqual(device.settings.brightness, 6)
        device.adjustBrightness(by: -3)
        XCTAssertEqual(device.settings.brightness, 3)
    }

    func testAdjustBrightnessClampsAtBounds() {
        let (device, _, _) = makeConnected(.onePro)
        let maxLevel = device.capabilities.brightnessLevelCount - 1
        device.setBrightness(maxLevel)
        device.adjustBrightness(by: 10)
        XCTAssertEqual(device.settings.brightness, maxLevel)
        device.setBrightness(0)
        device.adjustBrightness(by: -10)
        XCTAssertEqual(device.settings.brightness, 0)
    }

    func testCycleTintAdvances() {
        let (device, _, _) = makeConnected(.onePro)
        device.setTint(.clear)
        XCTAssertEqual(device.settings.tint, .clear)
        device.cycleTint()
        XCTAssertEqual(device.settings.tint, .shade)
        device.cycleTint()
        XCTAssertEqual(device.settings.tint, .theatre)
        device.cycleTint()
        XCTAssertEqual(device.settings.tint, .clear)
    }

    func testDisconnect() {
        let (device, discovery, transport) = makeConnected(.onePro)
        XCTAssertTrue(device.isConnected)
        discovery.simulateDisconnect(transport.usbIdentifier)
        XCTAssertFalse(device.isConnected)
    }

    func testUnsupportedFeatureOnAirRecordsUnsupported() {
        let (device, _, transport) = makeConnected(.air)
        device.setReadOnly(false)
        device.setUltrawide(true)

        XCTAssertTrue(transport.sentFrames.isEmpty)
        guard case .unsupported = device.lastOutcome else {
            return XCTFail("Expected .unsupported, got \(String(describing: device.lastOutcome))")
        }
        // Desired state for an unsupported feature is not flipped on.
        XCTAssertFalse(device.settings.ultrawideEnabled)
    }

    func testCanSendIsAlwaysFalseInV1() {
        let (device, _, _) = makeConnected(.onePro)
        XCTAssertFalse(device.canSend(.setBrightness(1)))
    }
}
