import XCTest
@testable import XREALDeskControl

final class DeviceCapabilitiesTests: XCTestCase {

    func testOneSeriesTintAnd3DoF() {
        for model in [XREALModel.onePro, .one, .oneS] {
            let caps = model.capabilities
            XCTAssertEqual(caps.tintLevels, TintLevel.allCases, "\(model) tint levels")
            XCTAssertTrue(caps.supportsOnboard3DoF, "\(model) 3DoF")
            XCTAssertTrue(caps.supportsTint, "\(model) supportsTint")
        }
    }

    func testAirSeriesNoTint() {
        for model in [XREALModel.air, .air2] {
            let caps = model.capabilities
            XCTAssertTrue(caps.tintLevels.isEmpty, "\(model) should have no tint levels")
            XCTAssertFalse(caps.supportsTint, "\(model) supportsTint")
            XCTAssertFalse(caps.supportsOnboard3DoF, "\(model) 3DoF")
        }
    }

    func testAir2ProHasTint() {
        let caps = XREALModel.air2Pro.capabilities
        XCTAssertFalse(caps.tintLevels.isEmpty)
        XCTAssertTrue(caps.supportsTint)
        // Still an air-series device: no onboard 3DoF.
        XCTAssertFalse(caps.supportsOnboard3DoF)
    }

    func testClampBrightnessBelowZero() {
        let caps = XREALModel.onePro.capabilities
        XCTAssertEqual(caps.clampBrightness(-5), 0)
        XCTAssertEqual(caps.clampBrightness(-1), 0)
    }

    func testClampBrightnessAboveMax() {
        let caps = XREALModel.onePro.capabilities
        let maxLevel = caps.brightnessLevelCount - 1
        XCTAssertEqual(caps.clampBrightness(caps.brightnessLevelCount + 100), maxLevel)
        XCTAssertEqual(caps.clampBrightness(maxLevel), maxLevel)
    }

    func testClampBrightnessInRange() {
        let caps = XREALModel.onePro.capabilities
        XCTAssertEqual(caps.clampBrightness(3), 3)
    }

    func testUnsupportedCapabilitiesClampToZero() {
        let caps = DeviceCapabilities.unknown
        XCTAssertEqual(caps.clampBrightness(5), 0)
        XCTAssertFalse(caps.supportsBrightness)
    }
}
