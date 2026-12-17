import Foundation
import os

/// M23: what Settings → TV Remote shows.
nonisolated enum CECRemoteStatus: Equatable, Sendable {
    case off, listening, notAvailable, noDisplay
}

/// M23 (D69, L5, L11): the TV's own remote, heard on the Mac's HDMI-CEC tunnel. Frames from the tunnel's listener
/// (`CECListening`) become `CECRemoteEvent`s (`CECRemoteFrame.parse`, L4) and are routed in the Siri Remote's order:
/// learning capture → the key's `cec` binding → volume and power (`onVolume` / `onPower`) → `ExternalRouter`. Holds
/// and repeats are MMTVL's own (`CECKeyHold`). A Standby from the TV cancels the hold and calls `onTVStandby`.
///
/// The listener's closures run on the tunnel's queue: they only yield into one `AsyncStream`, consumed by one task on
/// the main actor, so frames keep their order and the tunnel is never held. Bound presses are never logged above debug
/// (the PIN is entered with the arrows); an unbound key is logged at info, once per press.
final class CECRemoteInput {
    private static let logger = Logger(subsystem: "dev.mmtvl.launcher", category: "CEC")
    /// Frames and states waiting for the main actor; past this the oldest are dropped (a stalled main thread under a
    /// flood of frames can't grow memory; a lost Released ends at `CECRemoteTiming.maxHold`).
    static let bufferLimit = 64

    /// Volume Up/Down and Mute bound to a TV remote key.
    var onVolume: (VolumeAction) -> Void = { _ in }
    /// `power` and `powerMenu` bound to a TV remote key (never on a repeat).
    var onPower: (RemoteCommand) -> Void = { _ in }
    /// The TV sent Standby (L10's rules are the caller's, step 8).
    var onTVStandby: () -> Void = {}
    /// `status` changed, or (step 9) a new key press set `lastKey`: once per press, not for a TV's repeated Pressed
    /// while the key is held (Settings → TV Remote → Last Button).
    var onStatusChange: () -> Void = {}

    /// `.off` until `start()`, then what the listener last reported.
    private(set) var status: CECRemoteStatus = .off
    /// The last key pressed (any key, learnt, bound or not), on `now`'s clock.
    private(set) var lastKey: (code: UInt8, at: TimeInterval)?
    /// How many times the Accessibility notice was logged: once per run (`start()` resets it).
    private(set) var accessibilityNotices = 0

    private enum Message: Sendable {
        case frame([UInt8])
        case state(CECListenState)
    }

    private let inputRouter: InputRouter
    private let externalRouter: ExternalRouter
    private let listener: any CECListening
    private let now: () -> TimeInterval
    private let capture: (InputBinding.Trigger) -> Bool
    private var hold: CECKeyHold
    /// The code whose Pressed went to Settings' learning; its Released (and repeated Presseds) are dropped.
    private var capturedCode: UInt8?
    private var consumer: Task<Void, Never>?
    private var continuation: AsyncStream<Message>.Continuation?
    private var tickTask: Task<Void, Never>?
    private var loggedNeedsAccessibility = false

    /// `repeatsWhileHeld`: `CECRemoteTiming.repeatsWhileHeld`; tests pass both. `capture`: nil is
    /// `inputRouter.capture` (tests replace it, since that one also needs MMTVL active).
    init(inputRouter: InputRouter, externalRouter: ExternalRouter, listener: any CECListening,
         now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
         repeatsWhileHeld: Bool = CECRemoteTiming.repeatsWhileHeld,
         capture: ((InputBinding.Trigger) -> Bool)? = nil) {
        self.inputRouter = inputRouter
        self.externalRouter = externalRouter
        self.listener = listener
        self.now = now
        self.capture = capture ?? { inputRouter.capture($0) }
        hold = CECKeyHold(repeatsWhileHeld: repeatsWhileHeld)
    }

    /// Starts listening (once; a second call while running does nothing).
    func start() {
        guard consumer == nil else { return }
        loggedNeedsAccessibility = false
        let (stream, continuation) = AsyncStream.makeStream(of: Message.self,
                                                            bufferingPolicy: .bufferingNewest(Self.bufferLimit))
        self.continuation = continuation
        consumer = Task { [weak self] in
            for await message in stream {
                guard let self else { return }
                self.receive(message)
            }
        }
        // On the tunnel's queue: yield and return; the continuation holds neither the tunnel nor self.
        listener.startListening(onFrame: { continuation.yield(.frame($0)) },
                                onState: { continuation.yield(.state($0)) })
    }

    /// Stops listening, cancels the hold (no event) and sets the status to `.off`.
    func stop() {
        let wasRunning = consumer != nil
        listener.stopListening()
        continuation?.finish()
        continuation = nil
        consumer?.cancel()
        consumer = nil
        hold.cancel()
        capturedCode = nil
        stopTicks()
        if wasRunning { Self.logger.notice("TV remote: stopped") }
        setStatus(.off)
    }

    private func receive(_ message: Message) {
        // A message yielded before `stop()` finished the stream is dropped.
        guard consumer != nil, !Task.isCancelled else { return }
        switch message {
        case .frame(let bytes):
            guard let event = CECRemoteFrame.parse(bytes) else {
                Self.logger.debug("TV remote: ignored frame \(Self.hex(bytes), privacy: .public)")
                return
            }
            handle(event)
        case .state(let state):
            switch state {
            case .listening:
                Self.logger.notice("TV remote: listening")
                setStatus(.listening)
            case .notAvailable:
                Self.logger.notice("TV remote: HDMI-CEC not available")
                setStatus(.notAvailable)
            case .noDisplay:
                Self.logger.info("TV remote: no HDMI display")
                setStatus(.noDisplay)
            }
        }
    }

    /// One event from the TV (internal, for tests).
    func handle(_ event: CECRemoteEvent) {
        let time = now()
        switch event {
        case .pressed(let code):
            // Step 9: Settings' Last Button follows each press; a repeated Pressed of the held (or learnt) key isn't one.
            let isNewPress = capturedCode != code && !hold.holds(code, at: time)
            lastKey = (code, time)
            defer { if isNewPress { onStatusChange() } }
            // A TV repeating Pressed while the learnt key is held: still the learnt press.
            if capturedCode == code { return }
            capturedCode = nil
            // M7 L8: Settings is learning a button.
            if capture(.cec(code: code)) {
                capturedCode = code
                hold.cancel()
                updateTicks()
                return
            }
            let command = inputRouter.bindings.binding(cec: code)?.command
            if command == nil, !hold.holds(code, at: time) {
                // L11: how a user finds a key's code, like "Unbound key"; once per press, not per repeat.
                Self.logger.info("\(Self.unboundLogText(for: code), privacy: .public)")
            }
            for emit in hold.press(code, command: command, at: time) { route(emit.command, isRepeat: emit.isRepeat) }
            updateTicks()
        case .released:
            if capturedCode != nil {
                capturedCode = nil
                return
            }
            hold.release(at: time)
            updateTicks()
        case .standby:
            capturedCode = nil
            hold.cancel()
            updateTicks()
            onTVStandby()
        }
    }

    /// L5 (the Siri Remote's order), after the binding.
    private func route(_ command: RemoteCommand, isRepeat: Bool) {
        switch command {
        case .volumeUp: onVolume(.up)
        case .volumeDown: onVolume(.down)
        case .mute: onVolume(.mute)
        case .power, .powerMenu:
            // A key bound to Power that repeats acts once.
            if !isRepeat { onPower(command) }
        default:
            let outcome = externalRouter.route(command, isRepeat: isRepeat)
            // L11: never above debug (the PIN is entered with the arrows).
            Self.logger.debug("TV remote \(command.rawValue, privacy: .public)\(isRepeat ? " (repeat)" : "", privacy: .public)")
            if outcome == .needsAccessibility { noteNeedsAccessibility() }
        }
    }

    /// Logged once per run.
    private func noteNeedsAccessibility() {
        guard !loggedNeedsAccessibility else { return }
        loggedNeedsAccessibility = true
        accessibilityNotices += 1
        Self.logger.notice("TV remote can't control other apps without Accessibility")
    }

    private func setStatus(_ new: CECRemoteStatus) {
        guard new != status else { return }
        status = new
        onStatusChange()
    }

    /// The CEC digit keys 0–9 (`0x20`…`0x29`).
    nonisolated static let digitCodes: ClosedRange<UInt8> = 0x20...0x29

    /// L11's info line for an unbound key. A digit never says which one (security low: a PIN typed on the TV remote's
    /// number pad would be in the log); every other key keeps its name. Pure.
    nonisolated static func unboundLogText(for code: UInt8) -> String {
        digitCodes.contains(code) ? "Unbound TV remote key (a digit)" : "Unbound TV remote key \(CECUICommand.name(code))"
    }

    private static func hex(_ bytes: [UInt8]) -> String {
        bytes.map { String(format: "%02X", $0) }.joined(separator: ":")
    }

    // MARK: Ticks (repeats)

    private func updateTicks() {
        if hold.needsTicks {
            guard tickTask == nil else { return }
            tickTask = Task { [weak self] in
                while !Task.isCancelled {
                    try? await Task.sleep(for: CECRemoteTiming.tickInterval)
                    guard !Task.isCancelled, let self else { return }
                    for emit in self.hold.tick(at: self.now()) { self.route(emit.command, isRepeat: emit.isRepeat) }
                    if !self.hold.needsTicks {
                        self.tickTask = nil
                        return
                    }
                }
            }
        } else {
            stopTicks()
        }
    }

    private func stopTicks() {
        tickTask?.cancel()
        tickTask = nil
    }
}
