import Foundation
import Testing
@testable import MMTVL

struct PINFlowTests {
    @Test func verifyRightAndWrong() {
        var flow = PINFlow(purpose: .openSettings)
        #expect(flow.submit("0000", storedPIN: "1234") == .wrongPIN)
        #expect(flow.submit("1234", storedPIN: "1234") == .verified)
    }

    @Test func verifyWithoutStoredPINPasses() {
        var flow = PINFlow(purpose: .exitToDesktop)
        #expect(flow.submit("9999", storedPIN: nil) == .verified)
    }

    @Test func changeFlow() {
        var flow = PINFlow(purpose: .change)
        #expect(flow.stage == .verify)
        #expect(flow.submit("1234", storedPIN: "1234") == .next)
        #expect(flow.stage == .enterNew)
        #expect(flow.submit("5678", storedPIN: "1234") == .next)
        #expect(flow.stage == .confirmNew("5678"))
        #expect(flow.submit("5678", storedPIN: "1234") == .newPIN("5678"))
    }

    @Test func setNewMismatchStartsOver() {
        var flow = PINFlow(purpose: .setNew)
        #expect(flow.stage == .enterNew)
        #expect(flow.submit("1111", storedPIN: nil) == .next)
        #expect(flow.submit("2222", storedPIN: nil) == .mismatch)
        #expect(flow.stage == .enterNew)
    }

    /// M7h L15: the power menu's Relaunch and Restart.
    @Test func relaunchAndRestartVerify() {
        for purpose in [PINPurpose.relaunch, .restartMac] {
            var flow = PINFlow(purpose: purpose)
            #expect(flow.stage == .verify)
            #expect(flow.submit("4321", storedPIN: "1234") == .wrongPIN)
            #expect(flow.submit("1234", storedPIN: "1234") == .verified)
        }
    }

    /// M7m L9: the tile menu's edits and Tile Settings….
    @Test func tileActionVerifies() {
        for action in [TileMenuAction.hide, .tileSettings] {
            var flow = PINFlow(purpose: .tileAction(id: "plex", action: action))
            #expect(flow.stage == .verify)
            #expect(flow.submit("4321", storedPIN: "1234") == .wrongPIN)
            #expect(flow.submit("1234", storedPIN: "1234") == .verified)
        }
    }

    @Test func turnOff() {
        var flow = PINFlow(purpose: .turnOff)
        #expect(flow.submit("4321", storedPIN: "1234") == .wrongPIN)
        #expect(flow.submit("1234", storedPIN: "1234") == .removed)
    }
}

struct PINLockoutTests {
    private let start = Date(timeIntervalSinceReferenceDate: 1_000)

    @Test func fifthFailureLocks() {
        var lockout = PINLockout()
        for _ in 0..<4 { lockout.recordFailure(at: start) }
        #expect(lockout.remaining(at: start) == nil)
        lockout.recordFailure(at: start)
        #expect(lockout.remaining(at: start) == 60)
        #expect(lockout.remaining(at: start.addingTimeInterval(59.5)) == 1)
        #expect(lockout.remaining(at: start.addingTimeInterval(60)) == nil)
        #expect(lockout.lockedUntil == nil)
    }

    @Test func successClears() {
        var lockout = PINLockout()
        for _ in 0..<5 { lockout.recordFailure(at: start) }
        lockout.recordSuccess()
        #expect(lockout.remaining(at: start) == nil)
        #expect(lockout.failures == 0)
    }

    // M23 step 8a: the lockout escalates.

    /// Five wrong PINs at `time`, then the lock's length in whole seconds (nil = not locked).
    private func failRound(_ lockout: inout PINLockout, at time: Date) -> Int? {
        for _ in 0..<PINLockout.maxFailures { lockout.recordFailure(at: time) }
        return lockout.remaining(at: time)
    }

    @Test func scheduleByRound() {
        #expect(PINLockout.duration(forRound: 1) == 60)
        #expect(PINLockout.duration(forRound: 2) == 5 * 60)
        #expect(PINLockout.duration(forRound: 3) == 15 * 60)
        #expect(PINLockout.duration(forRound: 4) == 60 * 60)
        #expect(PINLockout.duration(forRound: 5) == 60 * 60)
        #expect(PINLockout.duration(forRound: 100) == 60 * 60)
    }

    @Test func eachRoundLocksLongerThenAnHourEachTime() {
        var lockout = PINLockout()
        var time = start
        var lengths: [Int?] = []
        for _ in 0..<5 {
            let length = failRound(&lockout, at: time)
            lengths.append(length)
            time += TimeInterval(length ?? 0)
            #expect(lockout.remaining(at: time) == nil)
        }
        #expect(lengths == [60, 300, 900, 3600, 3600])
        #expect(lockout.rounds == 5)
    }

    @Test func twentyWrongPINsLockForAtLeastFifteenMinutes() {
        var lockout = PINLockout()
        var time = start
        for _ in 0..<20 {
            // Each wrong PIN is entered as soon as entry opens again.
            if let left = lockout.remaining(at: time) { time += TimeInterval(left) }
            lockout.recordFailure(at: time)
        }
        let left = lockout.remaining(at: time)
        #expect((left ?? 0) >= 15 * 60)
    }

    @Test func aCorrectPINGoesBackToTheFirstRound() {
        var lockout = PINLockout()
        var time = start
        for _ in 0..<3 {
            time += TimeInterval(failRound(&lockout, at: time) ?? 0)
        }
        lockout.recordSuccess()
        #expect(lockout.rounds == 0)
        #expect(failRound(&lockout, at: time) == 60)
    }

    @Test func failuresWhileLockedDontCountOrExtend() {
        var lockout = PINLockout()
        #expect(failRound(&lockout, at: start) == 60)
        for second in 0..<10 { lockout.recordFailure(at: start + TimeInterval(second)) }
        #expect(lockout.failures == 0)
        #expect(lockout.rounds == 1)
        #expect(lockout.remaining(at: start + 30) == 30)
        // After the lock, the next round still needs a full 5 wrong PINs.
        let after = start + 60
        for _ in 0..<4 { lockout.recordFailure(at: after) }
        #expect(lockout.remaining(at: after) == nil)
        lockout.recordFailure(at: after)
        #expect(lockout.remaining(at: after) == 300)
    }
}
