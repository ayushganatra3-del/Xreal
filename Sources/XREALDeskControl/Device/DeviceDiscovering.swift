import Foundation

/// Watches for XREAL glasses connecting and disconnecting.
///
/// Abstracted behind a protocol so `DeviceManager` can be exercised in tests with
/// `MockDeviceDiscovery` and so the app degrades gracefully where IOKit isn't
/// available. Callbacks are always delivered on the main queue.
protocol DeviceDiscovering: AnyObject {
    var onConnect: ((HIDTransport) -> Void)? { get set }
    var onDisconnect: ((USBIdentifier) -> Void)? { get set }
    func start()
    func stop()
}

/// Test/preview discovery you drive manually.
final class MockDeviceDiscovery: DeviceDiscovering {
    var onConnect: ((HIDTransport) -> Void)?
    var onDisconnect: ((USBIdentifier) -> Void)?
    private(set) var isRunning = false

    func start() { isRunning = true }
    func stop() { isRunning = false }

    /// Simulate a device appearing.
    func simulateConnect(_ transport: HIDTransport) {
        onConnect?(transport)
    }

    /// Simulate a device being unplugged.
    func simulateDisconnect(_ identifier: USBIdentifier) {
        onDisconnect?(identifier)
    }
}
