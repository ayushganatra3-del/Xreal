import XCTest
@testable import XREALDeskControl

final class TintLevelTests: XCTestCase {

    func testComparableOrdering() {
        XCTAssertLessThan(TintLevel.clear, TintLevel.shade)
        XCTAssertLessThan(TintLevel.shade, TintLevel.theatre)
        XCTAssertLessThan(TintLevel.clear, TintLevel.theatre)
        XCTAssertEqual(TintLevel.allCases.sorted(), [.clear, .shade, .theatre])
    }

    func testNextWrapsFromTheatreToFirst() {
        let all = TintLevel.allCases
        XCTAssertEqual(TintLevel.clear.next(in: all), .shade)
        XCTAssertEqual(TintLevel.shade.next(in: all), .theatre)
        XCTAssertEqual(TintLevel.theatre.next(in: all), .clear)
    }

    func testNextWithEmptyAvailableReturnsSelf() {
        XCTAssertEqual(TintLevel.shade.next(in: []), .shade)
    }

    func testNextWhenCurrentMissingReturnsFirstAvailable() {
        // .clear not in the available set; falls back to first ordered element.
        XCTAssertEqual(TintLevel.clear.next(in: [.shade, .theatre]), .shade)
    }
}
