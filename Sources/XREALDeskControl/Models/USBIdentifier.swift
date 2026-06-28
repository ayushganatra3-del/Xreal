import Foundation

/// A USB vendor/product identifier pair.
///
/// Used to match connected hardware against the known-model registry and to
/// surface raw identifiers in the Advanced tab.
struct USBIdentifier: Hashable, Codable, Sendable, CustomStringConvertible {
    let vendorID: Int
    let productID: Int

    init(vendorID: Int, productID: Int) {
        self.vendorID = vendorID
        self.productID = productID
    }

    /// Hex form commonly seen in tooling, e.g. `0x3318:0x0435`.
    var description: String {
        String(format: "0x%04x:0x%04x", vendorID, productID)
    }

    var vendorIDHex: String { String(format: "0x%04x", vendorID) }
    var productIDHex: String { String(format: "0x%04x", productID) }
}
