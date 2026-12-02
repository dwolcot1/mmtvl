import CoreGraphics
import Foundation

/// macOS 27 opens a full-screen app (Plex HTPC) with the auto-hidden menu bar, and the app's full-screen title bar
/// under it, left revealed until the pointer moves near the top of the screen; a pointer warp doesn't count, only a
/// real mouse-moved event (seen on the MM, 27.2.1, 2026-12-01). After opening a full-screen app, `AppLauncher` checks
/// for the revealed menu bar and moves the pointer through `steps`, cheapest first, until it hides.
///
/// Pure: windows and the display in, a verdict and pointer paths out.
nonisolated enum FullScreenMenuBar {
    /// The menu bar window: at most this tall (30 points on the MM's 1080-point display).
    static let maximumHeight: CGFloat = 60
    /// Edge tolerance, in points.
    static let tolerance: CGFloat = 2

    /// One attempt: the pointer moves along `path`, then returns to where it was.
    enum Step: String, CaseIterable, Sendable {
        /// One point down-right and back.
        case nudge
        /// Up through the full-screen title bar (below the menu bar), then back.
        case nearTop
        /// Up to the top edge, then back.
        case topEdge
    }

    /// True when an on-screen window at the main menu level spans the top of `display` (CGWindowList coordinates).
    static func isRevealed(windows: [WindowSnapshot], display: CGRect, menuLevel: Int) -> Bool {
        windows.contains { window in
            guard window.layer == menuLevel, window.alpha > 0 else { return false }
            let bounds = window.bounds
            let atTop = abs(bounds.minY - display.minY) <= tolerance
            let spans = bounds.minX <= display.minX + tolerance && bounds.maxX >= display.maxX - tolerance
            return atTop && spans && bounds.height > 0 && bounds.height <= maximumHeight
        }
    }

    /// The display the app is full screen on: the one holding the centre of its largest window; nil when none does.
    static func display(appWindows: [WindowSnapshot], displays: [CGRect]) -> CGRect? {
        guard let largest = appWindows.filter({ $0.layer == 0 })
            .max(by: { $0.bounds.width * $0.bounds.height < $1.bounds.width * $1.bounds.height })
        else { return nil }
        let centre = CGPoint(x: largest.bounds.midX, y: largest.bounds.midY)
        return displays.first { $0.contains(centre) }
    }

    /// The pointer positions of `step`, from `start` (kept on `display`) and back to it. Every point is on `display`.
    static func path(_ step: Step, from start: CGPoint, display: CGRect) -> [CGPoint] {
        let home = clamp(start, to: display)
        let top = display.minY
        let ys: [CGFloat] = switch step {
        case .nudge: []
        case .nearTop: [150, 90, 60]
        case .topEdge: [40, 10, 0]
        }
        if ys.isEmpty {
            return [clamp(CGPoint(x: home.x + 1, y: home.y + 1), to: display), home]
        }
        let up = ys.map { clamp(CGPoint(x: home.x, y: top + $0), to: display) }
        return up + up.dropLast().reversed() + [home]
    }

    /// `point` moved inside `display` (the maximum edges are outside a CGRect, so one point in from them).
    static func clamp(_ point: CGPoint, to display: CGRect) -> CGPoint {
        CGPoint(x: min(max(point.x, display.minX), display.maxX - 1),
                y: min(max(point.y, display.minY), display.maxY - 1))
    }
}
