import Foundation
import Testing
@testable import MMTVL

/// M23 step 6 (L5): the TV remote's hold and repeat state machine.
struct CECKeyHoldTests {
    typealias Emit = CECKeyHold.Emit

    static let up: UInt8 = 0x01
    static let down: UInt8 = 0x02
    static let select: UInt8 = 0x00
    static let back: UInt8 = 0x0D
    static let blue: UInt8 = 0x71

    /// Ticks every 30 ms from `from` to `to`, collecting what they emit.
    static func ticks(_ hold: inout CECKeyHold, from: TimeInterval, to: TimeInterval) -> [Emit] {
        var emits: [Emit] = []
        var time = from
        while time <= to {
            emits += hold.tick(at: time)
            time += 0.03
        }
        return emits
    }

    @Test func aTapEmitsOnce() {
        var hold = CECKeyHold(repeatsWhileHeld: true)
        #expect(hold.press(Self.down, command: .down, at: 0) == [Emit(command: .down, isRepeat: false)])
        #expect(hold.needsTicks)
        #expect(Self.ticks(&hold, from: 0.03, to: 0.2).isEmpty)
        hold.release(at: 0.2)
        #expect(!hold.needsTicks)
        #expect(hold.heldCode == nil)
        #expect(Self.ticks(&hold, from: 0.2, to: 2).isEmpty)
    }

    @Test func aHeldDirectionRepeatsAfterTheDelay() {
        var hold = CECKeyHold(repeatsWhileHeld: true)
        _ = hold.press(Self.up, command: .up, at: 0)
        #expect(hold.tick(at: 0.44).isEmpty)
        #expect(hold.tick(at: 0.45) == [Emit(command: .up, isRepeat: true)])
        #expect(hold.tick(at: 0.5).isEmpty)
        #expect(hold.tick(at: 0.571) == [Emit(command: .up, isRepeat: true)])
        // A stalled main thread: one repeat per tick, never a burst.
        #expect(hold.tick(at: 3).count == 1)
        // Channel keys repeat too.
        var channel = CECKeyHold(repeatsWhileHeld: true)
        _ = channel.press(0x30, command: .channelUp, at: 0)
        #expect(channel.tick(at: 0.45) == [Emit(command: .channelUp, isRepeat: true)])
    }

    @Test func selectAndBackNeverRepeat() {
        for (code, command) in [(Self.select, RemoteCommand.select), (Self.back, .back), (0x09, .home),
                                (0x44, .playPause), (0x0A, .menu)] {
            var hold = CECKeyHold(repeatsWhileHeld: true)
            #expect(hold.press(code, command: command, at: 0) == [Emit(command: command, isRepeat: false)])
            #expect(!hold.needsTicks)
            #expect(Self.ticks(&hold, from: 0, to: 3).isEmpty)
            // The TV repeating Pressed while it's held: still one command.
            #expect(hold.press(code, command: command, at: 1).isEmpty)
        }
    }

    @Test func releaseStopsRepeats() {
        var hold = CECKeyHold(repeatsWhileHeld: true)
        _ = hold.press(Self.down, command: .down, at: 0)
        #expect(Self.ticks(&hold, from: 0.03, to: 1).count > 1)
        hold.release(at: 1)
        #expect(!hold.needsTicks)
        #expect(Self.ticks(&hold, from: 1, to: 3).isEmpty)
    }

    @Test func anotherKeyEndsTheFirstHold() {
        var hold = CECKeyHold(repeatsWhileHeld: true)
        _ = hold.press(Self.down, command: .down, at: 0)
        #expect(hold.press(Self.up, command: .up, at: 0.3) == [Emit(command: .up, isRepeat: false)])
        #expect(hold.heldCode == Self.up)
        // Only Up repeats, from its own press.
        let emits = Self.ticks(&hold, from: 0.33, to: 1)
        #expect(!emits.isEmpty)
        #expect(emits.allSatisfy { $0 == Emit(command: .up, isRepeat: true) })
        // A non-repeating key ends the repeat.
        var other = CECKeyHold(repeatsWhileHeld: true)
        _ = other.press(Self.down, command: .down, at: 0)
        _ = other.press(Self.select, command: .select, at: 0.1)
        #expect(!other.needsTicks)
        #expect(Self.ticks(&other, from: 0.1, to: 2).isEmpty)
    }

    @Test func anIdenticalPressedKeepsTheHoldAndEmitsNothing() {
        var hold = CECKeyHold(repeatsWhileHeld: true)
        _ = hold.press(Self.down, command: .down, at: 0)
        // A TV (or any device on the bus) repeating Pressed fast: no extra commands, the repeat timing is unchanged.
        var emits: [Emit] = []
        var time = 0.0
        while time < 1 {
            time += 0.025
            emits += hold.press(Self.down, command: .down, at: time)
            emits += hold.tick(at: time)
        }
        // Repeats at 0.45, then every 0.12 s (or a little later, on a tick): at most 5 in the first second.
        #expect(emits.allSatisfy { $0.isRepeat })
        #expect(emits.count >= 4 && emits.count <= 5)
        // It keeps the hold alive: still repeating 9 s in, 8 s being counted from the last Pressed.
        _ = hold.press(Self.down, command: .down, at: 7)
        #expect(hold.tick(at: 9) == [Emit(command: .down, isRepeat: true)])
    }

    @Test func aHoldEndsAfterEightSeconds() {
        var hold = CECKeyHold(repeatsWhileHeld: true)
        _ = hold.press(Self.down, command: .down, at: 0)
        // The Released is lost.
        #expect(hold.tick(at: 7.9).count == 1)
        #expect(hold.tick(at: 8.01).isEmpty)
        #expect(!hold.needsTicks)
        #expect(hold.heldCode == nil)
        #expect(hold.tick(at: 9).isEmpty)
        // A non-repeating hold also ends: the same key 8 s later is a new press.
        var select = CECKeyHold(repeatsWhileHeld: true)
        _ = select.press(Self.select, command: .select, at: 0)
        #expect(select.press(Self.select, command: .select, at: 5).isEmpty)
        #expect(select.press(Self.select, command: .select, at: 13.1) == [Emit(command: .select, isRepeat: false)])
    }

    @Test func anUnboundKeyEmitsNothing() {
        var hold = CECKeyHold(repeatsWhileHeld: true)
        #expect(hold.press(Self.blue, command: nil, at: 0).isEmpty)
        // Tracked, so it ends another key's hold and its Released is consumed.
        #expect(hold.heldCode == Self.blue)
        #expect(!hold.needsTicks)
        #expect(Self.ticks(&hold, from: 0, to: 2).isEmpty)
        #expect(hold.press(Self.blue, command: nil, at: 1).isEmpty)
        hold.release(at: 1)
        #expect(hold.heldCode == nil)
        // Without repeats, too.
        var plain = CECKeyHold(repeatsWhileHeld: false)
        #expect(plain.press(Self.blue, command: nil, at: 0).isEmpty)
        #expect(plain.press(Self.blue, command: nil, at: 0.1).isEmpty)
    }

    // MARK: repeatsWhileHeld false (step 2 (B) may choose it)

    @Test func withoutRepeatsEveryPressedIsOneCommand() {
        var hold = CECKeyHold(repeatsWhileHeld: false)
        #expect(hold.press(Self.down, command: .down, at: 0) == [Emit(command: .down, isRepeat: false)])
        #expect(!hold.needsTicks)
        #expect(Self.ticks(&hold, from: 0, to: 2).isEmpty)
        // The TV's own repeats of the held key: each one command, marked as a repeat.
        #expect(hold.press(Self.down, command: .down, at: 0.5) == [Emit(command: .down, isRepeat: true)])
        #expect(hold.press(Self.down, command: .down, at: 1.0) == [Emit(command: .down, isRepeat: true)])
        // Another key is a new press.
        #expect(hold.press(Self.up, command: .up, at: 1.1) == [Emit(command: .up, isRepeat: false)])
        // After Released, the same key is a new press.
        hold.release(at: 1.2)
        #expect(hold.press(Self.up, command: .up, at: 1.3) == [Emit(command: .up, isRepeat: false)])
        #expect(Self.ticks(&hold, from: 1.3, to: 3).isEmpty)
    }

    @Test func cancelEndsTheHoldSilently() {
        var hold = CECKeyHold(repeatsWhileHeld: true)
        _ = hold.press(Self.down, command: .down, at: 0)
        hold.cancel()
        #expect(hold.heldCode == nil)
        #expect(!hold.needsTicks)
        #expect(Self.ticks(&hold, from: 0, to: 2).isEmpty)
    }

    @Test func theDefaultFollowsTheTimingConstant() {
        #expect(CECKeyHold().repeatsWhileHeld == CECRemoteTiming.repeatsWhileHeld)
        #expect(CECRemoteTiming.maxHold == 8)
        #expect(CECRemoteTiming.repeatDelay == SiriRemoteTiming.repeatDelay)
        #expect(CECRemoteTiming.repeatInterval == SiriRemoteTiming.repeatInterval)
    }
}
