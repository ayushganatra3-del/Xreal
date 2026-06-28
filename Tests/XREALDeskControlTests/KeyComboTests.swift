import XCTest
import AppKit
import Carbon.HIToolbox
@testable import XREALDeskControl

final class KeyComboTests: XCTestCase {

    func testCarbonModifiersBits() {
        let combo = KeyCombo(keyCode: 0x11, modifiers: [.control, .option], keyLabel: "T")
        XCTAssertNotEqual(combo.carbonModifiers & UInt32(controlKey), 0)
        XCTAssertNotEqual(combo.carbonModifiers & UInt32(optionKey), 0)
        // No command or shift bits set.
        XCTAssertEqual(combo.carbonModifiers & UInt32(cmdKey), 0)
        XCTAssertEqual(combo.carbonModifiers & UInt32(shiftKey), 0)
    }

    func testDisplayString() {
        let combo = KeyCombo(keyCode: 0x11, modifiers: [.control, .option], keyLabel: "T")
        XCTAssertEqual(combo.displayString, "⌃⌥T")
    }

    func testModifierFlagsRoundTrip() {
        let combo = KeyCombo(keyCode: 0x11, modifiers: [.control, .option], keyLabel: "T")
        XCTAssertTrue(combo.modifierFlags.contains(.control))
        XCTAssertTrue(combo.modifierFlags.contains(.option))
        XCTAssertFalse(combo.modifierFlags.contains(.command))
        XCTAssertFalse(combo.modifierFlags.contains(.shift))
    }

    func testDisplayStringModifierOrderingWithAllFlags() {
        let combo = KeyCombo(keyCode: 0x00, modifiers: [.command, .control, .option, .shift], keyLabel: "A")
        // Order is ⌃⌥⇧⌘ followed by the label.
        XCTAssertEqual(combo.displayString, "⌃⌥⇧⌘A")
    }
}
