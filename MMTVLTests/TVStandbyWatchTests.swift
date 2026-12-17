import Foundation
import Testing
@testable import MMTVL

/// M23 step 8 (L10): a Standby from the TV goes home with `ReceiverPowerWatch`'s rules.
struct TVStandbyWatchTests {
    @Test func aStandbyGoesHomeOnce() {
        let time: TimeInterval = 1000
        let watch = TVStandbyWatch(now: { time })
        var calls: [String] = []
        // As AppDelegate wires it: the receiver watch's handler.
        watch.onTurnedOff = ReceiverPowerWatch.turnedOffHandler(stopPlayback: { calls.append("stop") },
                                                                goHome: { calls.append("home") })
        watch.standbySeen()
        #expect(calls == ["stop", "home"])
    }

    /// MMTVL's own Power-off sends Standby to all: that Standby (and any within 30 s) is its own.
    @Test func aStandbyWithin30SecondsOfOwnPowerOffIsIgnored() {
        var time: TimeInterval = 1000
        let watch = TVStandbyWatch(now: { time })
        var offs = 0
        watch.onTurnedOff = { offs += 1 }
        watch.noteOwnPowerOff()
        watch.standbySeen()
        time += ReceiverPowerWatch.ownPowerOffWindow - 1
        watch.standbySeen()
        #expect(offs == 0)
        time += 2
        watch.standbySeen()
        #expect(offs == 1)
    }

    @Test func aSecondStandbyWithin60SecondsIsIgnored() {
        var time: TimeInterval = 1000
        let watch = TVStandbyWatch(now: { time })
        var offs = 0
        watch.onTurnedOff = { offs += 1 }
        watch.standbySeen()
        time += ReceiverPowerWatch.turnedOffInterval - 1
        watch.standbySeen()
        #expect(offs == 1)
        time += 2
        watch.standbySeen()
        #expect(offs == 2)
    }

    /// Security review: any HDMI device can forge Standby frames (about 11 a second); a flood acts once.
    @Test func aFloodOfStandbysActsOnce() {
        var time: TimeInterval = 1000
        let watch = TVStandbyWatch(now: { time })
        var offs = 0
        watch.onTurnedOff = { offs += 1 }
        for _ in 0..<100 {
            watch.standbySeen()
            time += 0.01
        }
        #expect(offs == 1)
    }
}
