import Foundation

/// Read-only facts about a connected pair of glasses, gathered from USB/HID.
struct DeviceInfo: Identifiable, Codable, Sendable, Equatable {
    var model: XREALModel
    var usbIdentifier: USBIdentifier
    /// USB product string, e.g. "XREAL One Pro".
    var productName: String
    /// USB manufacturer string, e.g. "XREAL".
    var manufacturer: String
    var serialNumber: String?
    /// Firmware version if the device reports one; `nil` when unknown.
    /// v1 is read-only, so this may stay `nil` until a read command is verified.
    var firmwareVersion: String?
    /// IOKit location ID, useful for distinguishing two identical devices.
    var locationID: String?
    /// Number of HID interfaces exposed (diagnostic).
    var interfaceCount: Int?
    /// Every raw key/value we read, for the Advanced tab's raw view.
    var rawAttributes: [String: String]

    init(
        model: XREALModel,
        usbIdentifier: USBIdentifier,
        productName: String,
        manufacturer: String,
        serialNumber: String? = nil,
        firmwareVersion: String? = nil,
        locationID: String? = nil,
        interfaceCount: Int? = nil,
        rawAttributes: [String: String] = [:]
    ) {
        self.model = model
        self.usbIdentifier = usbIdentifier
        self.productName = productName
        self.manufacturer = manufacturer
        self.serialNumber = serialNumber
        self.firmwareVersion = firmwareVersion
        self.locationID = locationID
        self.interfaceCount = interfaceCount
        self.rawAttributes = rawAttributes
    }

    var id: String { serialNumber ?? usbIdentifier.description }

    var capabilities: DeviceCapabilities { model.capabilities }

    var displayName: String { model.displayName }

    var supportTier: SupportTier { model.supportTier }
}

extension DeviceInfo {
    /// A stand-in used for SwiftUI previews and the mock transport.
    static func sample(_ model: XREALModel = .onePro) -> DeviceInfo {
        let pid = XREALModelRegistry.knownModels.first(where: { $0.value == model })?.key
            ?? USBIdentifier(vendorID: XREALModelRegistry.vendorID, productID: 0x0435)
        return DeviceInfo(
            model: model,
            usbIdentifier: pid,
            productName: model.displayName,
            manufacturer: "XREAL",
            serialNumber: "DEMO-\(model.rawValue.uppercased())-0001",
            firmwareVersion: nil,
            locationID: "0x14100000",
            interfaceCount: 3,
            rawAttributes: [
                "VendorID": pid.vendorIDHex,
                "ProductID": pid.productIDHex,
                "Transport": "USB",
                "Product": model.displayName,
                "Manufacturer": "XREAL",
            ]
        )
    }
}
