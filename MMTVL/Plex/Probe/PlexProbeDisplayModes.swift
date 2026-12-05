#if MMTVL_DEV || DEBUG
import AppKit
import CoreGraphics

/// M17 L20, step 2.3: the display mode under test. Lists the screen's modes (with the duplicate low-resolution ones),
/// keeps one per refresh rate at the current size, switches, and puts the first mode back when the probe closes
/// (Home, Back from the list, MMTVL quitting). Switches are made with `CGCompleteDisplayConfiguration(.forAppOnly)`,
/// so macOS also puts the mode back if MMTVL ends without closing the probe (a crash). Logged (category `PlexProbe`):
/// sizes and rates only. A switch is a real HDMI re-sync on the TV; tests use `choices` over made-up modes only.
nonisolated enum PlexProbeDisplayModes {
    struct Mode: Equatable, Hashable, Sendable {
        /// Points.
        var width: Int
        var height: Int
        var pixelWidth: Int
        var pixelHeight: Int
        /// Hz; 0 when the display doesn't say (built-in panels).
        var refreshRate: Double
        /// `CGDisplayModeGetIODisplayModeID`.
        var modeID: Int32
        /// `CGDisplayModeIsUsableForDesktopGUI`.
        var isUsable: Bool = true

        /// "3840 × 2160".
        var sizeText: String { "\(pixelWidth) × \(pixelHeight)" }
        /// "23.976 Hz", or "Default Rate" for 0.
        var rateText: String { refreshRate > 0 ? String(format: "%.3f Hz", refreshRate) : "Default Rate" }
        /// Rates closer than 0.0005 Hz are the same rate (23.976 and 24.000 differ).
        var rateKey: Int { Int((refreshRate * 1000).rounded()) }
    }

    /// The modes at `current`'s size (points and pixels), one per refresh rate, highest rate first. `current` stands
    /// for its own rate; otherwise the first usable mode of a rate does. Modes not usable for the desktop are left out
    /// (except `current`).
    static func choices(from modes: [Mode], current: Mode) -> [Mode] {
        var byRate: [Int: Mode] = [current.rateKey: current]
        for mode in modes where mode.isUsable && mode.width == current.width && mode.height == current.height
            && mode.pixelWidth == current.pixelWidth && mode.pixelHeight == current.pixelHeight
            && byRate[mode.rateKey] == nil {
            byRate[mode.rateKey] = mode
        }
        return byRate.values.sorted { $0.refreshRate > $1.refreshRate }
    }

    /// The log line: "3840 × 2160: 60.000, 59.940, 24.000 Hz (now 60.000 Hz)". Sizes and rates only.
    static func logLine(choices: [Mode], current: Mode) -> String {
        let rates = choices.map { $0.refreshRate > 0 ? String(format: "%.3f", $0.refreshRate) : "default" }
        return "\(current.sizeText): \(rates.joined(separator: ", ")) Hz (now \(current.rateText))"
    }

    /// Does nothing: tests, and the model until the app gives it the live one.
    @MainActor final class Unavailable: PlexProbeDisplaySwitching {
        init() {}
        func choices() -> (modes: [Mode], current: Mode?) { ([], nil) }
        func switchTo(_ mode: Mode) -> Bool { false }
        func restore() {}
        var hasSwitched: Bool { false }
    }

    /// The real display: the screen of MMTVL's key (else main) window, else the main screen.
    @MainActor final class Live: PlexProbeDisplaySwitching {
        /// The display switched, and the mode it had before the first switch.
        private var original: (display: CGDirectDisplayID, mode: CGDisplayMode)?
        private var loggedDisplays: Set<CGDirectDisplayID> = []

        init() {}

        var hasSwitched: Bool { original != nil }

        private var display: CGDirectDisplayID? {
            if let original { return original.display }
            let screen = NSApp.keyWindow?.screen ?? NSApp.mainWindow?.screen ?? NSScreen.main
            return (screen?.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
        }

        private static func mode(_ mode: CGDisplayMode) -> Mode {
            Mode(width: mode.width, height: mode.height, pixelWidth: mode.pixelWidth, pixelHeight: mode.pixelHeight,
                 refreshRate: mode.refreshRate, modeID: mode.ioDisplayModeID, isUsable: mode.isUsableForDesktopGUI())
        }

        private static func allModes(of display: CGDirectDisplayID) -> [CGDisplayMode] {
            let options = [kCGDisplayShowDuplicateLowResolutionModes: kCFBooleanTrue] as CFDictionary
            return (CGDisplayCopyAllDisplayModes(display, options) as? [CGDisplayMode]) ?? []
        }

        func choices() -> (modes: [Mode], current: Mode?) {
            guard let display, let currentMode = CGDisplayCopyDisplayMode(display) else { return ([], nil) }
            let current = Self.mode(currentMode)
            let choices = PlexProbeDisplayModes.choices(from: Self.allModes(of: display).map(Self.mode), current: current)
            if loggedDisplays.insert(display).inserted {
                PlexProbeLog.logger.notice("Probe: display modes \(PlexProbeDisplayModes.logLine(choices: choices, current: current), privacy: .public)")
            }
            return (choices, current)
        }

        func switchTo(_ mode: Mode) -> Bool {
            guard let display else { return false }
            guard let target = Self.allModes(of: display).first(where: { Self.mode($0) == mode }) else {
                PlexProbeLog.logger.error("Probe: display mode \(mode.sizeText, privacy: .public) \(mode.rateText, privacy: .public) is no longer listed")
                return false
            }
            if original == nil, let current = CGDisplayCopyDisplayMode(display) {
                original = (display, current)
            }
            let ok = Self.configure(display, target)
            PlexProbeLog.logger.notice("Probe: display=\(mode.sizeText, privacy: .public) \(mode.rateText, privacy: .public)\(ok ? "" : " (refused)", privacy: .public)")
            return ok
        }

        func restore() {
            guard let original else { return }
            self.original = nil
            let ok = Self.configure(original.display, original.mode)
            PlexProbeLog.logger.notice("Probe: display mode put back to \(Self.mode(original.mode).rateText, privacy: .public)\(ok ? "" : " (refused)", privacy: .public)")
        }

        /// For this app only: macOS puts the user's mode back when MMTVL ends.
        private static func configure(_ display: CGDirectDisplayID, _ mode: CGDisplayMode) -> Bool {
            var config: CGDisplayConfigRef?
            guard CGBeginDisplayConfiguration(&config) == .success, let config else { return false }
            guard CGConfigureDisplayWithDisplayMode(config, display, mode, nil) == .success else {
                CGCancelDisplayConfiguration(config)
                return false
            }
            return CGCompleteDisplayConfiguration(config, .forAppOnly) == .success
        }
    }
}

/// The probe model's view of the display (a stub in tests: a test never switches this Mac's mode).
protocol PlexProbeDisplaySwitching: AnyObject {
    /// The modes to offer (`PlexProbeDisplayModes.choices`) and the current one; empty when unknown.
    func choices() -> (modes: [PlexProbeDisplayModes.Mode], current: PlexProbeDisplayModes.Mode?)
    func switchTo(_ mode: PlexProbeDisplayModes.Mode) -> Bool
    /// Puts back the mode in force before the first switch; nothing when none was made.
    func restore()
    var hasSwitched: Bool { get }
}
#endif
