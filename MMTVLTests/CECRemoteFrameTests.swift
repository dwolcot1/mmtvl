import Foundation
import Testing
@testable import MMTVL

/// M23 step 4 (L4, L6): the TV remote's frames, and the UI command names.
@Suite struct CECRemoteFrameTests {
    // MARK: parse (L4)

    @Test func aPressedFromTheTVToMMTVLIsPressed() {
        #expect(CECRemoteFrame.parse([0x04, 0x44, 0x01]) == .pressed(0x01))
        #expect(CECRemoteFrame.parse([0x04, 0x44, 0x00]) == .pressed(0x00))
        #expect(CECRemoteFrame.parse([0x04, 0x44, 0xFF]) == .pressed(0xFF))
    }

    @Test func aPressedWithExtraOperandsKeepsTheFirst() {
        #expect(CECRemoteFrame.parse([0x04, 0x44, 0x71, 0x01]) == .pressed(0x71))
    }

    @Test func aReleasedFromTheTVToMMTVLIsReleased() {
        #expect(CECRemoteFrame.parse([0x04, 0x45]) == .released)
    }

    @Test func aStandbyFromTheTVToAllOrToMMTVLIsStandby() {
        #expect(CECRemoteFrame.parse([0x0F, 0x36]) == .standby)
        #expect(CECRemoteFrame.parse([0x04, 0x36]) == .standby)
    }

    /// Extra operands are ignored, as CEC asks of a follower, up to the 16-byte limit.
    @Test func releasedAndStandbyIgnoreExtraBytes() {
        #expect(CECRemoteFrame.parse([0x04, 0x45, 0x01]) == .released)
        #expect(CECRemoteFrame.parse([0x0F, 0x36, 0x01]) == .standby)
        #expect(CECRemoteFrame.parse([0x04, 0x36, 0x01]) == .standby)
        let padding = Array(repeating: UInt8(0xAA), count: 14)
        #expect(CECRemoteFrame.parse([0x04, 0x45] + padding) == .released)
        #expect(CECRemoteFrame.parse([0x0F, 0x36] + padding) == .standby)
        #expect(CECRemoteFrame.parse([0x04, 0x36] + padding) == .standby)
    }

    @Test func otherInitiatorsAreIgnored() {
        // A playback device (4), the receiver (5), another source (8), unregistered (15) to address 4.
        for header: UInt8 in [0x44, 0x54, 0x84, 0xF4] {
            #expect(CECRemoteFrame.parse([header, 0x44, 0x01]) == nil)
            #expect(CECRemoteFrame.parse([header, 0x45]) == nil)
            #expect(CECRemoteFrame.parse([header, 0x36]) == nil)
        }
        // MMTVL's own broadcast Standby (4 to all), as it may show in the RX buffer.
        #expect(CECRemoteFrame.parse([0x4F, 0x36]) == nil)
        // The receiver's broadcast Standby.
        #expect(CECRemoteFrame.parse([0x5F, 0x36]) == nil)
    }

    @Test func otherDestinationsAreIgnored() {
        // The TV to the receiver (5) and to address 8.
        #expect(CECRemoteFrame.parse([0x05, 0x44, 0x01]) == nil)
        #expect(CECRemoteFrame.parse([0x08, 0x45]) == nil)
        #expect(CECRemoteFrame.parse([0x05, 0x36]) == nil)
    }

    @Test func aBroadcastPressedOrReleasedIsIgnored() {
        #expect(CECRemoteFrame.parse([0x0F, 0x44, 0x01]) == nil)
        #expect(CECRemoteFrame.parse([0x0F, 0x45]) == nil)
    }

    @Test func aPressedWithoutAnOperandIsIgnored() {
        #expect(CECRemoteFrame.parse([0x04, 0x44]) == nil)
    }

    @Test func otherOpcodesAreIgnored() {
        #expect(CECRemoteFrame.parse([0x04, 0x90, 0x00]) == nil)   // Report Power Status
        #expect(CECRemoteFrame.parse([0x04, 0x00, 0x44, 0x00]) == nil)   // Feature Abort of a Pressed
        #expect(CECRemoteFrame.parse([0x0F, 0x82, 0x10, 0x00]) == nil)   // Active Source
    }

    @Test func aFrameLongerThanSixteenBytesIsIgnored() {
        let pressed: [UInt8] = [0x04, 0x44, 0x01] + Array(repeating: 0, count: 14)
        #expect(pressed.count == 17)
        #expect(CECRemoteFrame.parse(pressed) == nil)
        #expect(CECRemoteFrame.parse(Array(pressed.prefix(16))) == .pressed(0x01))
        #expect(CECRemoteFrame.parse([0x04, 0x45] + Array(repeating: 0, count: 15)) == nil)
        #expect(CECRemoteFrame.parse([0x0F, 0x36] + Array(repeating: 0, count: 15)) == nil)
    }

    @Test func anEmptyFrameIsIgnored() {
        #expect(CECRemoteFrame.parse([]) == nil)
    }

    @Test func aPollIsIgnored() {
        // A header-only frame (the tunnel hands these over too).
        for header: UInt8 in [0x04, 0x0F, 0x44, 0x00] {
            #expect(CECRemoteFrame.parse([header]) == nil)
        }
    }

    @Test func everyFirstOperandParsesWithoutTrapping() {
        for code in 0...255 {
            let byte = UInt8(code)
            #expect(CECRemoteFrame.parse([0x04, 0x44, byte]) == .pressed(byte))
            #expect(CECRemoteFrame.parse([0x0F, 0x44, byte]) == nil)
            #expect(!CECUICommand.name(byte).isEmpty)
        }
    }

    /// Security review of step 3: any bytes, of any length, never trap, and only the TV's frames give an event.
    @Test func arbitraryBytesNeverTrapAndOnlyTheTVsFramesCount() {
        func check(_ bytes: [UInt8]) -> Bool {
            guard let event = CECRemoteFrame.parse(bytes) else { return true }
            guard bytes.count >= 2, bytes.count <= 16 else { return false }
            switch event {
            case .pressed(let code):
                return bytes.count >= 3 && bytes[0] == 0x04 && bytes[1] == 0x44 && bytes[2] == code
            case .released:
                return bytes[0] == 0x04 && bytes[1] == 0x45
            case .standby:
                return (bytes[0] == 0x04 || bytes[0] == 0x0F) && bytes[1] == 0x36
            }
        }

        var failures = 0
        // Exhaustive for lengths 0, 1 and 2.
        if !check([]) { failures += 1 }
        for a in 0...255 {
            if !check([UInt8(a)]) { failures += 1 }
            for b in 0...255 where !check([UInt8(a), UInt8(b)]) { failures += 1 }
        }
        // Seeded (deterministic) random frames of lengths 3…17, with the interesting headers and opcodes mixed in.
        var state: UInt64 = 0x9E37_79B9_7F4A_7C15
        func next() -> UInt8 {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return UInt8(truncatingIfNeeded: state >> 33)
        }
        let headers: [UInt8] = [0x04, 0x0F, 0x40, 0x4F]
        let opcodes: [UInt8] = [0x44, 0x45, 0x36]
        var events = 0
        for length in 3...17 {
            for i in 0..<4000 {
                var bytes = (0..<length).map { _ in next() }
                if i % 2 == 0 { bytes[0] = headers[Int(next()) % headers.count] }
                if i % 3 == 0 { bytes[1] = opcodes[Int(next()) % opcodes.count] }
                if !check(bytes) { failures += 1 }
                if CECRemoteFrame.parse(bytes) != nil { events += 1 }
            }
        }
        #expect(failures == 0)
        // The mix does reach the accepting paths.
        #expect(events > 0)
    }

    // MARK: names (L6)

    @Test func everyResearchedCodeHasItsName() {
        let expected: [UInt8: String] = [
            0x00: "Select", 0x01: "Up", 0x02: "Down", 0x03: "Left", 0x04: "Right",
            0x09: "Root Menu", 0x0A: "Setup Menu", 0x0B: "Contents Menu", 0x0C: "Favorite Menu", 0x0D: "Back",
            0x10: "Media Top Menu",
            0x20: "0", 0x21: "1", 0x22: "2", 0x23: "3", 0x24: "4", 0x25: "5", 0x26: "6", 0x27: "7", 0x28: "8",
            0x29: "9", 0x2A: "Dot", 0x2B: "Enter", 0x2C: "Clear",
            0x30: "Channel Up", 0x31: "Channel Down", 0x32: "Previous Channel", 0x35: "Display Information",
            0x37: "Page Up", 0x38: "Page Down",
            0x40: "Power", 0x41: "Volume Up", 0x42: "Volume Down", 0x43: "Mute",
            0x44: "Play", 0x45: "Stop", 0x46: "Pause", 0x47: "Record", 0x48: "Rewind", 0x49: "Fast Forward",
            0x4B: "Skip Forward", 0x4C: "Skip Backward", 0x53: "EPG", 0x60: "Play Function",
            0x61: "Pause-Play Function",
            0x71: "Blue", 0x72: "Red", 0x73: "Green", 0x74: "Yellow", 0x75: "F5",
        ]
        for (code, name) in expected {
            #expect(CECUICommand.name(code) == name, "code \(code)")
        }
    }

    @Test func everyDefaultCodeHasAName() {
        // L7's table (step 5's `cecDefaults`).
        let defaults: [UInt8] = [0x01, 0x02, 0x03, 0x04, 0x00, 0x2B, 0x0D, 0x09, 0x0A, 0x0B,
                                 0x44, 0x46, 0x60, 0x61, 0x49, 0x4B, 0x48, 0x4C, 0x30, 0x37, 0x31, 0x38]
        for code in defaults {
            #expect(!CECUICommand.name(code).hasPrefix("Key 0x"), "code \(code)")
        }
    }

    @Test func anUnknownCodeIsNamedByItsHex() {
        #expect(CECUICommand.name(0x52) == "Key 0x52")
        #expect(CECUICommand.name(0x05) == "Key 0x05")
        #expect(CECUICommand.name(0xFF) == "Key 0xFF")
    }
}
