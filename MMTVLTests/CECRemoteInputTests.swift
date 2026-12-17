import Foundation
import Testing
@testable import MMTVL

/// A `CECListening` that keeps the closures it's given, so tests deliver frames and states as the tunnel would (from
/// a queue of its own).
nonisolated final class FakeCECListener: CECListening, @unchecked Sendable {
    private let lock = NSLock()
    private var onFrame: (@Sendable ([UInt8]) -> Void)?
    private var onState: (@Sendable (CECListenState) -> Void)?
    private var startCount = 0
    private var stopCount = 0
    /// The tunnel's queue stand-in.
    let queue = DispatchQueue(label: "test.cec.listener")

    var starts: Int { lock.withLock { startCount } }
    var stops: Int { lock.withLock { stopCount } }
    var isListening: Bool { lock.withLock { onFrame != nil } }

    func startListening(onFrame: @escaping @Sendable ([UInt8]) -> Void,
                        onState: @escaping @Sendable (CECListenState) -> Void) {
        lock.withLock {
            startCount += 1
            self.onFrame = onFrame
            self.onState = onState
        }
    }

    func stopListening() {
        lock.withLock {
            stopCount += 1
            onFrame = nil
            onState = nil
        }
    }

    /// Delivers the frames one after another on the listener's queue, as one burst.
    func deliver(_ frames: [[UInt8]]) {
        let onFrame = lock.withLock { self.onFrame }
        queue.sync { for frame in frames { onFrame?(frame) } }
    }

    func report(_ state: CECListenState) {
        let onState = lock.withLock { self.onState }
        queue.sync { onState?(state) }
    }
}

/// M23 step 6 (L5, L11): the TV remote's events routed like the Siri Remote's.
struct CECRemoteInputTests {
    final class Harness {
        let listener = FakeCECListener()
        let inputRouter = InputRouter(bindings: .defaults)
        let input: CECRemoteInput
        var time: TimeInterval = 0
        var launcherInFront = true
        var canPost = true
        /// Settings is learning a button.
        var learning = false
        var captured: [InputBinding.Trigger] = []
        var dispatched: [(command: RemoteCommand, isGlobal: Bool, isRepeat: Bool)] = []
        var posted: [ExternalKey] = []
        var volumes: [VolumeAction] = []
        var powers: [RemoteCommand] = []
        var standbys = 0
        var statusChanges = 0

        init(repeatsWhileHeld: Bool = true) {
            weak var harness: Harness?
            let external = ExternalRouter(isLauncherInFront: { harness?.launcherInFront ?? false },
                                          dispatch: { harness?.dispatched.append(($0, $1, $2)) },
                                          canPostEvents: { harness?.canPost ?? false },
                                          postExternal: { harness?.posted.append($0) })
            input = CECRemoteInput(inputRouter: inputRouter, externalRouter: external, listener: listener,
                                   now: { harness?.time ?? 0 }, repeatsWhileHeld: repeatsWhileHeld,
                                   capture: { trigger in
                                       guard let harness, harness.learning else { return false }
                                       harness.captured.append(trigger)
                                       harness.learning = false
                                       return true
                                   })
            harness = self
            input.onVolume = { [unowned self] in volumes.append($0) }
            input.onPower = { [unowned self] in powers.append($0) }
            input.onTVStandby = { [unowned self] in standbys += 1 }
            input.onStatusChange = { [unowned self] in statusChanges += 1 }
        }

        var commands: [RemoteCommand] { dispatched.map(\.command) }

        func tap(_ code: UInt8) {
            input.handle(.pressed(code))
            input.handle(.released)
        }
    }

    /// Waits (up to 2 s) for the consuming task on the main actor to catch up.
    static func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<400 where !condition() {
            try? await Task.sleep(for: .milliseconds(5))
        }
    }

    @Test func learningTakesThePressFirst() {
        let harness = Harness()
        harness.learning = true
        harness.input.handle(.pressed(0x71))
        #expect(harness.captured == [.cec(code: 0x71)])
        // The TV repeating the learnt key's Pressed while held, then its Released: nothing.
        harness.input.handle(.pressed(0x71))
        harness.input.handle(.released)
        #expect(harness.captured.count == 1)
        #expect(harness.dispatched.isEmpty)
        // A bound key learnt: it isn't routed either.
        harness.learning = true
        harness.input.handle(.pressed(0x01))
        harness.input.handle(.released)
        #expect(harness.captured == [.cec(code: 0x71), .cec(code: 0x01)])
        #expect(harness.dispatched.isEmpty)
        // After learning, the key acts as bound.
        harness.tap(0x01)
        #expect(harness.commands == [.up])
        #expect(harness.input.lastKey?.code == 0x01)
    }

    @Test func aBoundKeyRoutesItsCommand() {
        let harness = Harness()
        harness.tap(0x01)
        harness.tap(0x0D)
        harness.tap(0x09)
        #expect(harness.commands == [.up, .back, .home])
        #expect(harness.dispatched.allSatisfy { !$0.isGlobal && !$0.isRepeat })
        // Another app in front: Home is a global Home, others are keys for that app.
        harness.launcherInFront = false
        harness.tap(0x09)
        harness.tap(0x02)
        #expect(harness.dispatched.last.map { $0.command == .home && $0.isGlobal } == true)
        #expect(harness.posted.count == 1)
        // Unbound keys do nothing; no Accessibility is noted once per run.
        harness.tap(0x71)
        #expect(harness.posted.count == 1)
        harness.canPost = false
        harness.tap(0x02)
        harness.tap(0x03)
        #expect(harness.input.accessibilityNotices == 1)
        #expect(harness.posted.count == 1)
    }

    @Test func volumeGoesToOnVolume() {
        let harness = Harness()
        let bindings = harness.inputRouter.bindings.bindings + [
            InputBinding(trigger: .cec(code: 0x41), command: .volumeUp, isGlobal: true, label: "TV Remote Volume Up"),
            InputBinding(trigger: .cec(code: 0x42), command: .volumeDown, isGlobal: true, label: "TV Remote Volume Down"),
            InputBinding(trigger: .cec(code: 0x43), command: .mute, isGlobal: true, label: "TV Remote Mute"),
        ]
        harness.inputRouter.bindings = KeyBindings(bindings)
        harness.tap(0x41)
        harness.tap(0x42)
        harness.tap(0x43)
        #expect(harness.volumes == [.up, .down, .mute])
        #expect(harness.dispatched.isEmpty)
    }

    @Test func powerNeverRepeats() {
        for repeats in [true, false] {
            let harness = Harness(repeatsWhileHeld: repeats)
            let bindings = harness.inputRouter.bindings.bindings + [
                InputBinding(trigger: .cec(code: 0x40), command: .power, isGlobal: true, label: "TV Remote Power"),
                InputBinding(trigger: .cec(code: 0x71), command: .powerMenu, isGlobal: true, label: "TV Remote Blue"),
            ]
            harness.inputRouter.bindings = KeyBindings(bindings)
            // Held, with the TV repeating Pressed.
            for step in 0..<10 {
                harness.time = Double(step) * 0.2
                harness.input.handle(.pressed(0x40))
            }
            harness.input.handle(.released)
            harness.tap(0x71)
            #expect(harness.powers == [.power, .powerMenu])
            #expect(harness.dispatched.isEmpty)
        }
    }

    @Test func standbyCancelsTheHoldAndCallsOnTVStandby() async {
        let harness = Harness()
        harness.input.handle(.pressed(0x02))
        #expect(harness.commands == [.down])
        harness.input.handle(.standby)
        #expect(harness.standbys == 1)
        // No repeat comes after the standby, whatever the time.
        harness.time = 2
        try? await Task.sleep(for: .milliseconds(100))
        #expect(harness.commands == [.down])
        // The same key afterwards is a new press.
        harness.input.handle(.pressed(0x02))
        #expect(harness.commands == [.down, .down])
        harness.input.stop()
    }

    @Test func stopCancelsTheHold() async {
        let harness = Harness()
        harness.input.start()
        harness.input.handle(.pressed(0x02))
        harness.input.stop()
        harness.time = 2
        try? await Task.sleep(for: .milliseconds(100))
        #expect(harness.commands == [.down])
        #expect(harness.listener.stops == 1)
        #expect(!harness.listener.isListening)
        #expect(harness.input.status == .off)
    }

    @Test func aHeldDirectionRepeatsThroughTheTicks() async {
        let harness = Harness()
        harness.input.handle(.pressed(0x02))
        harness.time = 0.5
        await Self.waitUntil { harness.commands.count >= 2 }
        #expect(harness.commands.prefix(2) == [.down, .down])
        #expect(harness.dispatched.dropFirst().allSatisfy { $0.isRepeat })
        harness.input.handle(.released)
        let count = harness.dispatched.count
        harness.time = 3
        try? await Task.sleep(for: .milliseconds(100))
        #expect(harness.dispatched.count == count)
        harness.input.stop()
    }

    /// M23 step 9: Settings' Last Button refreshes once per press: not for the TV's repeated Pressed while held, not
    /// for a Released.
    @Test func eachNewPressReportsAStatusChangeOnce() {
        let harness = Harness()
        harness.input.handle(.pressed(0x01))
        #expect(harness.statusChanges == 1)
        #expect(harness.input.lastKey?.code == 0x01)
        harness.time += 0.2
        harness.input.handle(.pressed(0x01))   // the TV repeating Pressed while the key is held
        harness.input.handle(.released)
        #expect(harness.statusChanges == 1)
        harness.input.handle(.pressed(0x01))   // pressed again
        harness.input.handle(.pressed(0x02))   // another key, no Released between
        #expect(harness.statusChanges == 3)
        harness.input.handle(.released)
        // A learnt press counts once too, its repeats don't.
        harness.learning = true
        harness.input.handle(.pressed(0x71))
        harness.input.handle(.pressed(0x71))
        harness.input.handle(.released)
        #expect(harness.statusChanges == 4)
        #expect(harness.input.lastKey?.code == 0x71)
    }

    @Test func statusFollowsTheListener() async {
        let harness = Harness()
        #expect(harness.input.status == .off)
        harness.input.start()
        #expect(harness.listener.starts == 1)
        // A second start while running does nothing.
        harness.input.start()
        #expect(harness.listener.starts == 1)
        harness.listener.report(.notAvailable)
        await Self.waitUntil { harness.input.status == .notAvailable }
        #expect(harness.input.status == .notAvailable)
        harness.listener.report(.listening)
        await Self.waitUntil { harness.input.status == .listening }
        #expect(harness.input.status == .listening)
        harness.listener.report(.noDisplay)
        await Self.waitUntil { harness.input.status == .noDisplay }
        #expect(harness.input.status == .noDisplay)
        harness.input.stop()
        #expect(harness.input.status == .off)
        #expect(harness.statusChanges == 4)
        // Started again, it listens again.
        harness.input.start()
        #expect(harness.listener.starts == 2)
        harness.input.stop()
    }

    @Test func framesKeepTheirOrder() async {
        let harness = Harness()
        harness.input.start()
        // Pressed Down, Released, Pressed Down in a burst from the tunnel's queue: two presses, so two commands (out
        // of order, the second Pressed would only keep the first hold alive). Frames that aren't the TV's are ignored.
        harness.listener.deliver([[0x04, 0x44, 0x02], [0x40, 0x44, 0x01], [0x04, 0x45], [0x04, 0x44, 0x02],
                                  [0x0F, 0x44, 0x03]])
        await Self.waitUntil { harness.commands.count >= 2 }
        #expect(harness.commands == [.down, .down])
        // A standby from the TV arrives too.
        harness.listener.deliver([[0x04, 0x45], [0x0F, 0x36]])
        await Self.waitUntil { harness.standbys == 1 }
        #expect(harness.standbys == 1)
        harness.input.stop()
        // After stop, nothing more arrives.
        harness.listener.deliver([[0x04, 0x44, 0x01]])
        try? await Task.sleep(for: .milliseconds(50))
        #expect(harness.commands == [.down, .down])
    }

    @Test func aBurstOfIdenticalPressedsIsOneCommand() async {
        let harness = Harness()
        harness.input.start()
        // A device flooding the bus with the TV's Pressed for Select: one command per press, not per frame.
        harness.listener.deliver(Array(repeating: [0x04, 0x44, 0x00], count: 40))
        await Self.waitUntil { !harness.commands.isEmpty }
        try? await Task.sleep(for: .milliseconds(50))
        #expect(harness.commands == [.select])
        harness.input.stop()
    }

    /// Security low: a PIN typed on the TV remote's number pad never reaches the log.
    @Test func anUnboundDigitIsLoggedWithoutItsValue() {
        for code in UInt8(0x20)...UInt8(0x29) {
            let text = CECRemoteInput.unboundLogText(for: code)
            #expect(text == "Unbound TV remote key (a digit)")
            #expect(!text.contains { $0.isNumber })
            #expect(!text.lowercased().contains(String(format: "%02x", code)))
        }
        #expect(CECRemoteInput.unboundLogText(for: 0x71) == "Unbound TV remote key Blue")
        #expect(CECRemoteInput.unboundLogText(for: 0x2A) == "Unbound TV remote key Dot")
        #expect(CECRemoteInput.unboundLogText(for: 0x52) == "Unbound TV remote key Key 0x52")
        // Settings still learns digits by name.
        #expect(CECUICommand.name(0x25) == "5")
    }

    @Test func withoutRepeatsEachPressedIsACommand() {
        let harness = Harness(repeatsWhileHeld: false)
        harness.input.handle(.pressed(0x02))
        harness.time = 0.5
        harness.input.handle(.pressed(0x02))
        harness.input.handle(.released)
        #expect(harness.commands == [.down, .down])
        #expect(harness.dispatched.map(\.isRepeat) == [false, true])
    }
}
