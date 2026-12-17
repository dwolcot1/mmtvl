import Foundation

/// M23 L5: the TV remote's timings, in one place for tuning on the TV. Repeats use the Siri Remote's.
nonisolated enum CECRemoteTiming {
    /// A held direction or channel key repeats after this, then every `repeatInterval`.
    static let repeatDelay: TimeInterval = SiriRemoteTiming.repeatDelay
    static let repeatInterval: TimeInterval = SiriRemoteTiming.repeatInterval
    /// A hold ends this long after its last Pressed, so a lost Released can't scroll forever.
    static let maxHold: TimeInterval = 8
    /// L5: true, MMTVL makes its own repeats while a key is held (the TV sends Released). Step 2 (B) may set it false
    /// (the TV sends no Released): then every Pressed seen is one command and nothing repeats.
    static let repeatsWhileHeld = true
    /// How often `CECRemoteInput` ticks the hold while `needsTicks`.
    static let tickInterval: Duration = SiriRemoteTiming.tickInterval
}

/// M23 L5: the TV remote's one held key, and the repeats MMTVL makes for it. Pure: the caller passes the time
/// (seconds on a monotonic clock) and calls `tick(at:)` while `needsTicks`.
///
/// A Pressed emits its command once. While the key is held, `up`, `down`, `left`, `right`, `channelUp` and
/// `channelDown` repeat after `repeatDelay`, then every `repeatInterval`, at most one per tick. The hold ends on
/// Released, on a Pressed of another key, or `maxHold` after its last Pressed. An identical Pressed during the hold
/// only keeps it alive (emits nothing), so a device repeating Pressed can't make commands faster than the repeats.
///
/// With `repeatsWhileHeld` false, every Pressed emits (the held code again as `isRepeat: true`) and `tick` emits
/// nothing.
nonisolated struct CECKeyHold: Sendable {
    struct Emit: Equatable, Sendable {
        var command: RemoteCommand
        var isRepeat: Bool
    }

    /// The commands a held key repeats.
    static let repeatingCommands: Set<RemoteCommand> = [.up, .down, .left, .right, .channelUp, .channelDown]

    private struct Held: Sendable {
        let code: UInt8
        /// nil = unbound: tracked (so its Released is consumed), emits nothing.
        let command: RemoteCommand?
        /// The last Pressed of this code (`maxHold` counts from it).
        var lastPressedAt: TimeInterval
        /// The next repeat; nil when the command doesn't repeat (or repeats are off).
        var nextRepeatAt: TimeInterval?
    }

    let repeatsWhileHeld: Bool
    private var held: Held?

    /// `repeatsWhileHeld`: `CECRemoteTiming.repeatsWhileHeld`; tests pass both.
    init(repeatsWhileHeld: Bool = CECRemoteTiming.repeatsWhileHeld) {
        self.repeatsWhileHeld = repeatsWhileHeld
    }

    /// The code being held, if any (an expired hold still shows until the next press, tick or cancel).
    var heldCode: UInt8? { held?.code }

    /// True while a repeat is pending: the owner should call `tick(at:)` every `CECRemoteTiming.tickInterval`.
    var needsTicks: Bool { held?.nextRepeatAt != nil }

    /// Whether a Pressed of `code` at `now` would only continue the hold (the same key, not expired).
    func holds(_ code: UInt8, at now: TimeInterval) -> Bool {
        guard let held else { return false }
        return held.code == code && now - held.lastPressedAt <= CECRemoteTiming.maxHold
    }

    mutating func press(_ code: UInt8, command: RemoteCommand?, at now: TimeInterval) -> [Emit] {
        if let current = held, now - current.lastPressedAt > CECRemoteTiming.maxHold {
            held = nil
        }
        if var current = held, current.code == code {
            current.lastPressedAt = now
            held = current
            // L5: the same key seen again only keeps the hold alive. Without MMTVL's repeats, it is one more press.
            guard !repeatsWhileHeld, let command = current.command else { return [] }
            return [Emit(command: command, isRepeat: true)]
        }
        // A new key (or the first): the old hold ends, the new one starts.
        var state = Held(code: code, command: command, lastPressedAt: now, nextRepeatAt: nil)
        guard let command else {
            held = state
            return []
        }
        if repeatsWhileHeld, Self.repeatingCommands.contains(command) {
            state.nextRepeatAt = now + CECRemoteTiming.repeatDelay
        }
        held = state
        return [Emit(command: command, isRepeat: false)]
    }

    /// Released: the hold ends (Released names no key; the TV holds one key at a time).
    mutating func release(at now: TimeInterval) {
        held = nil
    }

    /// A repeat when one is due (at most one per tick: a stalled main thread doesn't burst), or the hold's end after
    /// `maxHold`.
    mutating func tick(at now: TimeInterval) -> [Emit] {
        guard var state = held else { return [] }
        if now - state.lastPressedAt > CECRemoteTiming.maxHold {
            held = nil
            return []
        }
        guard repeatsWhileHeld, let nextRepeatAt = state.nextRepeatAt, now >= nextRepeatAt,
              let command = state.command else { return [] }
        state.nextRepeatAt = now + CECRemoteTiming.repeatInterval
        held = state
        return [Emit(command: command, isRepeat: true)]
    }

    /// Ends the hold with no event (stop, standby).
    mutating func cancel() {
        held = nil
    }
}
