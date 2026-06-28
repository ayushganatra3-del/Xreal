import XCTest
@testable import XREALDeskControl

final class ModelRegistryTests: XCTestCase {

    private func model(forPID pid: Int) -> XREALModel? {
        XREALModelRegistry.model(for: USBIdentifier(vendorID: XREALModelRegistry.vendorID, productID: pid))
    }

    func testVendorID() {
        XCTAssertEqual(XREALModelRegistry.vendorID, 0x3318)
        XCTAssertTrue(XREALModelRegistry.isXREALVendor(0x3318))
        XCTAssertFalse(XREALModelRegistry.isXREALVendor(0x1234))
    }

    func testOnePro() {
        XCTAssertEqual(model(forPID: 0x0435), .onePro)
        XCTAssertEqual(model(forPID: 0x0436), .onePro)
    }

    func testOne() {
        XCTAssertEqual(model(forPID: 0x0437), .one)
        XCTAssertEqual(model(forPID: 0x0438), .one)
    }

    func testOneS() {
        XCTAssertEqual(model(forPID: 0x043d), .oneS)
        XCTAssertEqual(model(forPID: 0x043e), .oneS)
    }

    func testAirFamily() {
        XCTAssertEqual(model(forPID: 0x0424), .air)
        XCTAssertEqual(model(forPID: 0x0428), .air2)
        XCTAssertEqual(model(forPID: 0x0432), .air2Pro)
        XCTAssertEqual(model(forPID: 0x0426), .air2Ultra)
    }

    func testUnknownPIDReturnsNil() {
        XCTAssertNil(model(forPID: 0x9999))
        XCTAssertNil(model(forPID: 0x0000))
    }

    func testUnknownVendorReturnsNil() {
        XCTAssertNil(XREALModelRegistry.model(for: USBIdentifier(vendorID: 0x1234, productID: 0x0435)))
    }

    func testConvenienceModelForVendorProduct() {
        XCTAssertEqual(
            XREALModelRegistry.model(forVendorID: XREALModelRegistry.vendorID, productID: 0x0435),
            .onePro
        )
    }
}
