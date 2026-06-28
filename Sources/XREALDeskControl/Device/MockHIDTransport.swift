import Foundation

/// In-memory transport for previews, tests, and "no hardware attached" runs.
///
/// Records every frame it is asked to send so tests can assert on transmission
/// behavior, and returns a canned `DeviceInfo`.
final class MockHIDTransport: HIDTransport {
    private(set) var isOpen = false
    let usbIdentifier: USBIdentifier
    let info: DeviceInfo

    /// Frames the device layer attempted to send (in order).
    private(set) var sentFrames: [HIDFrame] = []

    /// When set, `send`/`getFeatureReport` throw this to simulate I/O failure.
    var injectedError: DeviceError?

    init(info: DeviceInfo = .sample()) {
        self.info = info
        self.usbIdentifier = info.usbIdentifier
    }

    func open() throws {
        if let injectedError { throw injectedError }
        isOpen = true
    }

    func close() {
        isOpen = false
    }

    func readDeviceInfo() throws -> DeviceInfo {
        if let injectedError { throw injectedError }
        return info
    }

    func send(_ frame: HIDFrame) throws {
        if let injectedError { throw injectedError }
        guard isOpen else { throw DeviceError.notConnected }
        sentFrames.append(frame)
    }

    func getFeatureReport(reportID: UInt8, maxLength: Int) throws -> Data {
        if let injectedError { throw injectedError }
        return Data()
    }
}
