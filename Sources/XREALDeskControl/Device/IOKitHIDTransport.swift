import Foundation

#if canImport(IOKit)
import IOKit
import IOKit.hid

/// Real HID transport backed by an `IOHIDDevice` (macOS).
final class IOKitHIDTransport: HIDTransport {
    private let device: IOHIDDevice
    let usbIdentifier: USBIdentifier
    private(set) var isOpen = false

    init(device: IOHIDDevice) {
        self.device = device
        let vid = IOKitHIDTransport.intProperty(device, kIOHIDVendorIDKey) ?? 0
        let pid = IOKitHIDTransport.intProperty(device, kIOHIDProductIDKey) ?? 0
        self.usbIdentifier = USBIdentifier(vendorID: vid, productID: pid)
    }

    func open() throws {
        guard !isOpen else { return }
        let result = IOHIDDeviceOpen(device, IOOptionBits(kIOHIDOptionsTypeNone))
        switch result {
        case kIOReturnSuccess:
            isOpen = true
        case kIOReturnNotPermitted, kIOReturnNotPrivileged, kIOReturnExclusiveAccess:
            throw DeviceError.permissionDenied
        default:
            throw DeviceError.io("IOHIDDeviceOpen failed (\(Self.hex(result)))")
        }
    }

    func close() {
        guard isOpen else { return }
        IOHIDDeviceClose(device, IOOptionBits(kIOHIDOptionsTypeNone))
        isOpen = false
    }

    func readDeviceInfo() throws -> DeviceInfo {
        guard let model = XREALModelRegistry.model(for: usbIdentifier) else {
            throw DeviceError.unsupportedModel(usbIdentifier)
        }

        let product = Self.stringProperty(device, kIOHIDProductKey) ?? model.displayName
        let manufacturer = Self.stringProperty(device, kIOHIDManufacturerKey) ?? "XREAL"
        let serial = Self.stringProperty(device, kIOHIDSerialNumberKey)
        let location = Self.intProperty(device, kIOHIDLocationIDKey).map { Self.hex($0) }
        let usbVersion = Self.intProperty(device, kIOHIDVersionNumberKey)

        var raw: [String: String] = [
            "VendorID": usbIdentifier.vendorIDHex,
            "ProductID": usbIdentifier.productIDHex,
            "Product": product,
            "Manufacturer": manufacturer,
            "Transport": Self.stringProperty(device, kIOHIDTransportKey) ?? "USB",
        ]
        if let serial { raw["SerialNumber"] = serial }
        if let location { raw["LocationID"] = location }
        if let usbVersion { raw["USBVersion"] = Self.hex(usbVersion) }
        if let primaryUsage = Self.intProperty(device, kIOHIDPrimaryUsageKey) {
            raw["PrimaryUsage"] = String(primaryUsage)
        }

        // Firmware is intentionally left nil: v1 is read-only and the firmware
        // read command for XREAL One is not yet verified. USBVersion above is the
        // USB bcdDevice, not the glasses' firmware revision.
        return DeviceInfo(
            model: model,
            usbIdentifier: usbIdentifier,
            productName: product,
            manufacturer: manufacturer,
            serialNumber: serial,
            firmwareVersion: nil,
            locationID: location,
            interfaceCount: nil,
            rawAttributes: raw
        )
    }

    func send(_ frame: HIDFrame) throws {
        guard isOpen else { throw DeviceError.notConnected }
        let type: IOHIDReportType = frame.kind == .feature ? kIOHIDReportTypeFeature : kIOHIDReportTypeOutput
        let result = frame.payload.withUnsafeBytes { (buffer: UnsafeRawBufferPointer) -> IOReturn in
            guard let base = buffer.bindMemory(to: UInt8.self).baseAddress else { return kIOReturnNoMemory }
            return IOHIDDeviceSetReport(device, type, CFIndex(frame.reportID), base, buffer.count)
        }
        guard result == kIOReturnSuccess else {
            throw DeviceError.io("IOHIDDeviceSetReport failed (\(Self.hex(result)))")
        }
    }

    func getFeatureReport(reportID: UInt8, maxLength: Int) throws -> Data {
        guard isOpen else { throw DeviceError.notConnected }
        var length = maxLength
        var buffer = [UInt8](repeating: 0, count: maxLength)
        let result = IOHIDDeviceGetReport(device, kIOHIDReportTypeFeature, CFIndex(reportID), &buffer, &length)
        guard result == kIOReturnSuccess else {
            throw DeviceError.io("IOHIDDeviceGetReport failed (\(Self.hex(result)))")
        }
        return Data(buffer.prefix(length))
    }

    // MARK: - Property helpers

    static func stringProperty(_ device: IOHIDDevice, _ key: String) -> String? {
        IOHIDDeviceGetProperty(device, key as CFString) as? String
    }

    static func intProperty(_ device: IOHIDDevice, _ key: String) -> Int? {
        (IOHIDDeviceGetProperty(device, key as CFString) as? NSNumber)?.intValue
    }

    private static func hex(_ value: Int) -> String { String(format: "0x%08x", value) }
    private static func hex(_ value: IOReturn) -> String { String(format: "0x%08x", value) }
}
#endif
