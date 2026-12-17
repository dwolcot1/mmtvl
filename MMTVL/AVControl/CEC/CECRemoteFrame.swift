import Foundation

// M23 step 4 (D69, L4, L6): frames heard on the CEC tunnel (`CECListening`) turned into the TV remote's events.
// The tunnel hands over every frame in its RX buffer, from any initiator, unfiltered; this is the filter. Only the
// TV's own frames count: User Control Pressed and Released from address 0 (the TV) to address 4 (MMTVL), and
// Standby from the TV to all or to 4. Everything else is nil. Pure.

/// One thing the TV's remote did. Pure.
nonisolated enum CECRemoteEvent: Equatable, Sendable {
    /// User Control Pressed, with its UI command code.
    case pressed(UInt8)
    /// User Control Released.
    case released
    /// The TV went to standby (its own remote turned it off).
    case standby
}

nonisolated enum CECRemoteFrame {
    /// The TV (initiator 0) to MMTVL (logical address 4).
    static let tvToMMTVL: UInt8 = 0x04
    /// The TV (initiator 0) to all (broadcast, 15).
    static let tvToAll: UInt8 = 0x0F
    static let userControlPressed: UInt8 = 0x44
    static let userControlReleased: UInt8 = 0x45
    static let standbyOpcode: UInt8 = 0x36
    /// A CEC frame is at most 16 bytes (header, opcode, 14 operands).
    static let maxLength = 16

    /// L4. nil for anything else: other initiators or destinations, a broadcast Pressed or Released, a Pressed
    /// without its operand, a poll (header only), an empty frame, or one longer than 16 bytes. Extra operands after
    /// the ones read are ignored, as CEC asks of a follower. Never traps, whatever the bytes. Pure.
    static func parse(_ bytes: [UInt8]) -> CECRemoteEvent? {
        guard bytes.count >= 2, bytes.count <= maxLength else { return nil }
        let header = bytes[0]
        let opcode = bytes[1]
        switch opcode {
        case userControlPressed:
            guard header == tvToMMTVL, bytes.count >= 3 else { return nil }
            return .pressed(bytes[2])
        case userControlReleased:
            guard header == tvToMMTVL else { return nil }
            return .released
        case standbyOpcode:
            guard header == tvToMMTVL || header == tvToAll else { return nil }
            return .standby
        default:
            return nil
        }
    }
}

nonisolated enum CECUICommand {
    /// L6: the names of the UI command codes (CEC 1.4, Linux `cec.h`), for "TV Remote <name>".
    private static let names: [UInt8: String] = [
        0x00: "Select",
        0x01: "Up",
        0x02: "Down",
        0x03: "Left",
        0x04: "Right",
        0x09: "Root Menu",
        0x0A: "Setup Menu",
        0x0B: "Contents Menu",
        0x0C: "Favorite Menu",
        0x0D: "Back",
        0x10: "Media Top Menu",
        0x20: "0",
        0x21: "1",
        0x22: "2",
        0x23: "3",
        0x24: "4",
        0x25: "5",
        0x26: "6",
        0x27: "7",
        0x28: "8",
        0x29: "9",
        0x2A: "Dot",
        0x2B: "Enter",
        0x2C: "Clear",
        0x30: "Channel Up",
        0x31: "Channel Down",
        0x32: "Previous Channel",
        0x35: "Display Information",
        0x37: "Page Up",
        0x38: "Page Down",
        0x40: "Power",
        0x41: "Volume Up",
        0x42: "Volume Down",
        0x43: "Mute",
        0x44: "Play",
        0x45: "Stop",
        0x46: "Pause",
        0x47: "Record",
        0x48: "Rewind",
        0x49: "Fast Forward",
        0x4B: "Skip Forward",
        0x4C: "Skip Backward",
        0x53: "EPG",
        0x60: "Play Function",
        0x61: "Pause-Play Function",
        0x71: "Blue",
        0x72: "Red",
        0x73: "Green",
        0x74: "Yellow",
        0x75: "F5",
    ]

    /// "Up", "Blue", "Key 0x52". Pure.
    static func name(_ code: UInt8) -> String {
        names[code] ?? String(format: "Key 0x%02X", code)
    }
}
