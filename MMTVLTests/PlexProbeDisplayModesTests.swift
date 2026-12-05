#if MMTVL_DEV || DEBUG
import Foundation
import Testing
@testable import MMTVL

/// M17 step 2.3: display-mode picking, a pure function over made-up modes. No test switches this Mac's display.
struct PlexProbeDisplayModesTests {
    private typealias Mode = PlexProbeDisplayModes.Mode

    private func mode(_ id: Int32, _ rate: Double, points: (Int, Int) = (1920, 1080), pixels: (Int, Int) = (3840, 2160),
                      usable: Bool = true) -> Mode {
        Mode(width: points.0, height: points.1, pixelWidth: pixels.0, pixelHeight: pixels.1, refreshRate: rate,
             modeID: id, isUsable: usable)
    }

    @Test func keepsOnePerRateAtTheCurrentSizeHighestFirst() {
        let current = mode(1, 60)
        let modes = [
            current,
            mode(2, 59.94), mode(3, 50), mode(4, 24), mode(5, 23.976),
            mode(6, 24),                                     // a second 24 Hz mode: the first one stays
            mode(7, 60, pixels: (1920, 1080)),                // the duplicate low-resolution mode: another pixel size
            mode(8, 30, points: (2560, 1440), pixels: (5120, 2880)),
            mode(9, 25, usable: false),                       // not usable for the desktop
        ]
        let choices = PlexProbeDisplayModes.choices(from: modes, current: current)
        #expect(choices.map(\.refreshRate) == [60, 59.94, 50, 24, 23.976])
        #expect(choices.map(\.modeID) == [1, 2, 3, 4, 5])
    }

    @Test func theCurrentModeStandsForItsRate() {
        let current = mode(10, 60)
        let choices = PlexProbeDisplayModes.choices(from: [mode(11, 60), mode(12, 24), current], current: current)
        #expect(choices.first == current)
        #expect(choices.count == 2)
    }

    @Test func theCurrentModeIsKeptEvenWhenNotListedOrUsable() {
        let current = mode(20, 60, usable: false)
        #expect(PlexProbeDisplayModes.choices(from: [], current: current) == [current])
    }

    @Test func aDisplayWithoutRatesHasOneChoice() {
        let current = mode(30, 0)
        let choices = PlexProbeDisplayModes.choices(from: [current, mode(31, 0), mode(32, 0)], current: current)
        #expect(choices == [current])
        #expect(current.rateText == "Default Rate")
    }

    @Test func theLogLineHasSizesAndRatesOnly() {
        let current = mode(1, 60)
        let line = PlexProbeDisplayModes.logLine(choices: [current, mode(5, 23.976)], current: current)
        #expect(line == "3840 × 2160: 60.000, 23.976 Hz (now 60.000 Hz)")
    }
}
#endif
