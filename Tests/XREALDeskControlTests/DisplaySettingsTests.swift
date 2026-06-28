import XCTest
@testable import XREALDeskControl

final class DisplaySettingsTests: XCTestCase {

    func testClampedToAirDisablesUnsupportedFeatures() {
        let air = XREALModel.air.capabilities
        let settings = DisplaySettings(
            brightness: 4,
            tint: .theatre,
            screenSizeInches: 500,
            screenDistanceMeters: 99,
            position: ScreenPosition(horizontal: 5, vertical: -5),
            anchored: true,
            sideViewEnabled: true,
            ultrawideEnabled: true
        )

        let clamped = settings.clamped(to: air)

        XCTAssertFalse(clamped.anchored)
        XCTAssertFalse(clamped.sideViewEnabled)
        XCTAssertFalse(clamped.ultrawideEnabled)
        XCTAssertEqual(clamped.tint, .clear)

        // Brightness clamps into range.
        XCTAssertEqual(clamped.brightness, air.clampBrightness(4))
        // Size clamps to model max.
        XCTAssertLessThanOrEqual(clamped.screenSizeInches, air.maxScreenSizeInches)
        XCTAssertGreaterThanOrEqual(clamped.screenSizeInches, ScreenGeometry.minScreenSizeInches)
        // Distance clamps to range.
        XCTAssertTrue(ScreenGeometry.distanceRange.contains(clamped.screenDistanceMeters))
        // Position clamps to range.
        XCTAssertTrue(ScreenGeometry.positionRange.contains(clamped.position.horizontal))
        XCTAssertTrue(ScreenGeometry.positionRange.contains(clamped.position.vertical))
    }

    func testClampedSizeBelowMinimumRaisesToMinimum() {
        let onePro = XREALModel.onePro.capabilities
        let settings = DisplaySettings(screenSizeInches: 1)
        let clamped = settings.clamped(to: onePro)
        XCTAssertEqual(clamped.screenSizeInches, ScreenGeometry.minScreenSizeInches)
    }

    func testSettingPrimaryModeSideView() {
        let settings = DisplaySettings(ultrawideEnabled: true)
        let result = settings.settingPrimaryMode(.sideView)
        XCTAssertTrue(result.sideViewEnabled)
        XCTAssertFalse(result.ultrawideEnabled)
        XCTAssertEqual(result.primaryMode, .sideView)
    }

    func testPrimaryModeDerivation() {
        XCTAssertEqual(DisplaySettings(anchored: false).primaryMode, .follow)
        XCTAssertEqual(DisplaySettings(anchored: true).primaryMode, .anchored)
        XCTAssertEqual(DisplaySettings(sideViewEnabled: true).primaryMode, .sideView)
        XCTAssertEqual(DisplaySettings(ultrawideEnabled: true).primaryMode, .ultrawide)
        // Ultrawide takes precedence over side view.
        XCTAssertEqual(
            DisplaySettings(sideViewEnabled: true, ultrawideEnabled: true).primaryMode,
            .ultrawide
        )
    }

    func testSettingPrimaryModeRoundTripsThroughDerivation() {
        for mode in DisplayMode.allCases {
            let result = DisplaySettings().settingPrimaryMode(mode)
            XCTAssertEqual(result.primaryMode, mode, "mode \(mode)")
        }
    }
}
