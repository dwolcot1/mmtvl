import CoreGraphics
import Testing
@testable import MMTVL

/// macOS 27's menu bar left showing over a full-screen app (`FullScreenMenuBar`). Window values are the MM's,
/// captured on 2026-12-01 with Plex HTPC just opened.
struct FullScreenMenuBarTests {
    private let display = CGRect(x: 0, y: 0, width: 1920, height: 1080)
    private let menuLevel = 24

    private func window(_ rect: CGRect, layer: Int, alpha: Double = 1, pid: pid_t = 485) -> WindowSnapshot {
        WindowSnapshot(pid: pid, layer: layer, alpha: alpha, bounds: rect)
    }

    /// What the MM showed: WindowServer's menu bar, Plex's title bar under it, Plex's full-screen window.
    private var plexWithMenuBar: [WindowSnapshot] {
        [window(CGRect(x: 0, y: 0, width: 1920, height: 30), layer: 24),
         window(CGRect(x: 0, y: 30, width: 1920, height: 44), layer: 0, pid: 24109),
         window(CGRect(x: 0, y: 0, width: 1920, height: 1080), layer: 0, pid: 24109)]
    }

    @Test func menuBarOverFullScreenAppIsRevealed() {
        #expect(FullScreenMenuBar.isRevealed(windows: plexWithMenuBar, display: display, menuLevel: menuLevel))
    }

    @Test func noMenuLevelWindowIsNotRevealed() {
        let windows = plexWithMenuBar.filter { $0.layer != menuLevel }
        #expect(!FullScreenMenuBar.isRevealed(windows: windows, display: display, menuLevel: menuLevel))
    }

    /// Mid-animation into a Space (the MM's first capture): the menu bar is off to the side, not across the display.
    @Test func menuBarSlidingInFromTheSideIsNot() {
        let windows = [window(CGRect(x: 655, y: 0, width: 1920, height: 30), layer: 24)]
        #expect(!FullScreenMenuBar.isRevealed(windows: windows, display: display, menuLevel: menuLevel))
    }

    @Test func transparentOrLowOrTallWindowsAreNot() {
        let transparent = window(CGRect(x: 0, y: 0, width: 1920, height: 30), layer: 24, alpha: 0)
        let lower = window(CGRect(x: 0, y: 40, width: 1920, height: 30), layer: 24)
        let tall = window(CGRect(x: 0, y: 0, width: 1920, height: 1080), layer: 24)
        for candidate in [transparent, lower, tall] {
            #expect(!FullScreenMenuBar.isRevealed(windows: [candidate], display: display, menuLevel: menuLevel))
        }
    }

    @Test func secondDisplayUsesItsOwnTop() {
        let second = CGRect(x: 1920, y: -200, width: 2560, height: 1440)
        let bar = window(CGRect(x: 1920, y: -200, width: 2560, height: 24), layer: 24)
        #expect(FullScreenMenuBar.isRevealed(windows: [bar], display: second, menuLevel: menuLevel))
        #expect(!FullScreenMenuBar.isRevealed(windows: [bar], display: display, menuLevel: menuLevel))
    }

    @Test func displayIsTheOneUnderTheAppsLargestWindow() {
        let second = CGRect(x: 1920, y: -200, width: 2560, height: 1440)
        let plex = [window(CGRect(x: 1920, y: -200, width: 2560, height: 44), layer: 0, pid: 24109),
                    window(second, layer: 0, pid: 24109)]
        #expect(FullScreenMenuBar.display(appWindows: plex, displays: [display, second]) == second)
        #expect(FullScreenMenuBar.display(appWindows: plexWithMenuBar.filter { $0.pid == 24109 },
                                          displays: [display, second]) == display)
        #expect(FullScreenMenuBar.display(appWindows: [], displays: [display]) == nil)
    }

    @Test func nudgeIsOnePointAndBack() {
        let start = CGPoint(x: 455, y: 216)
        #expect(FullScreenMenuBar.path(.nudge, from: start, display: display)
            == [CGPoint(x: 456, y: 217), start])
    }

    @Test func nearTopStaysBelowTheMenuBarAndReturns() {
        let start = CGPoint(x: 455, y: 216)
        let path = FullScreenMenuBar.path(.nearTop, from: start, display: display)
        #expect(path.map(\.y) == [150, 90, 60, 90, 150, 216])
        #expect(path.allSatisfy { $0.x == 455 })
        #expect(path.allSatisfy { $0.y > 30 })
    }

    @Test func topEdgeReachesTheTopAndReturns() {
        let start = CGPoint(x: 455, y: 216)
        let path = FullScreenMenuBar.path(.topEdge, from: start, display: display)
        #expect(path.map(\.y) == [40, 10, 0, 10, 40, 216])
        #expect(path.last == start)
    }

    @Test func pathsStayOnTheDisplay() {
        let offScreen = CGPoint(x: 5000, y: -50)
        for step in FullScreenMenuBar.Step.allCases {
            let path = FullScreenMenuBar.path(step, from: offScreen, display: display)
            #expect(path.allSatisfy { display.contains($0) })
        }
    }

    @Test func pathsOnASecondDisplayAreRelativeToItsTop() {
        let second = CGRect(x: 1920, y: -200, width: 2560, height: 1440)
        let path = FullScreenMenuBar.path(.topEdge, from: CGPoint(x: 2000, y: 300), display: second)
        #expect(path[2] == CGPoint(x: 2000, y: -200))
        #expect(path.allSatisfy { second.contains($0) })
    }
}
