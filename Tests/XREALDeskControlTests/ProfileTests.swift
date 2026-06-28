import XCTest
@testable import XREALDeskControl

final class ProfileTests: XCTestCase {

    func testBuiltInsCount() {
        XCTAssertEqual(Profile.builtIns.count, 5)
    }

    func testAllBuiltInsFlagged() {
        XCTAssertTrue(Profile.builtIns.allSatisfy(\.isBuiltIn))
    }

    func testBuiltInIDsUnique() {
        let ids = Profile.builtIns.map(\.id)
        XCTAssertEqual(Set(ids).count, ids.count)
        XCTAssertEqual(Profile.builtInIDs.count, ids.count)
    }

    func testBuiltInsContainExpectedProfiles() {
        let ids = Set(Profile.builtIns.map(\.id))
        for profile in [Profile.coding, .movie, .libraryBright, .night, .travel] {
            XCTAssertTrue(ids.contains(profile.id), "\(profile.name) missing from builtIns")
        }
    }
}
