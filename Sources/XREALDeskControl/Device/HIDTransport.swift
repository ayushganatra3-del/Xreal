import Foundation

/// Low-level read/write access to one HID device.
///
/// Two concrete implementations exist: `IOKitHIDTransport` (real hardware via
/// IOHIDManager) and `MockHIDTransport` (previews, tests, and running without
/// glasses attached).
protocol HIDTransport: AnyObject {
    var isOpen: Bool { get }

    /// USB vendor/product identifier of the underlying device.
    var usbIdentifier: USBIdentifier { get }

    /// Open the device for I/O. Safe to call when already open.
    func open() throws

    /// Close the device and release OS resources.
    func close()

    /// Read static device facts (USB strings, IDs, location, firmware if known).
    func readDeviceInfo() throws -> DeviceInfo

    /// Write one report. Throws `DeviceError.io` on failure. Only ever called for
    /// frames produced by a `DeviceCommandSet`; the v1 read-only set produces none.
    func send(_ frame: HIDFrame) throws

    /// Read a feature report (diagnostic / future firmware reads).
    func getFeatureReport(reportID: UInt8, maxLength: Int) throws -> Data
}
