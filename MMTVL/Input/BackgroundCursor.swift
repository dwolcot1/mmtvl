import CoreGraphics
import Darwin
import os

/// Hides the pointer while another app is in front (the macOS 27 menu bar fix, `AppLauncher.hideRevealedMenuBar`).
///
/// The fix's pointer nudge is a real mouse move, which shows a pointer that was hidden until it moved; MMTVL's own
/// hide (`NSCursor.setHiddenUntilMouseMoves`) works only while MMTVL is active. `CGDisplayHideCursor` from a background
/// app needs WindowServer's private connection property "SetsCursorInBackground" (`CGSSetConnectionProperty`, the
/// method pointer-hiding utilities use). Both private symbols are looked up at run time; without them nothing happens
/// and that is logged. **Experimental** (build 50): unverified on macOS 27.
///
/// The hide lasts until `show()`: trackpad mode or the phone's pointer (`PhonePointer.perform`), and MMTVL becoming
/// active (which then hides it its own way). Hides are counted by WindowServer, so this keeps at most one.
final class BackgroundCursor {
    static let shared = BackgroundCursor()
    private static let logger = Logger(subsystem: "dev.mmtvl.launcher", category: "AppLauncher")

    private typealias DefaultConnection = @convention(c) () -> Int32
    private typealias SetConnectionProperty = @convention(c) (Int32, Int32, CFString, CFTypeRef) -> Int32

    private(set) var isHidden = false
    private var backgroundAllowed = false

    /// Hides the pointer on every display, from the background too. False when it couldn't.
    @discardableResult
    func hide() -> Bool {
        guard !isHidden else { return true }
        guard allowInBackground() else { return false }
        let result = CGDisplayHideCursor(CGMainDisplayID())
        guard result == .success else {
            Self.logger.error("Pointer hide failed: CGError \(result.rawValue)")
            return false
        }
        isHidden = true
        return true
    }

    /// Undoes `hide()`; nothing when it isn't hidden.
    func show() {
        guard isHidden else { return }
        isHidden = false
        let result = CGDisplayShowCursor(CGMainDisplayID())
        if result != .success { Self.logger.error("Pointer show failed: CGError \(result.rawValue)") }
    }

    /// Sets "SetsCursorInBackground" on MMTVL's WindowServer connection once.
    private func allowInBackground() -> Bool {
        if backgroundAllowed { return true }
        let handle = UnsafeMutableRawPointer(bitPattern: -2)  // RTLD_DEFAULT
        guard let connectionSymbol = dlsym(handle, "_CGSDefaultConnection"),
              let setSymbol = dlsym(handle, "CGSSetConnectionProperty")
        else {
            Self.logger.error("Pointer hide unavailable: WindowServer connection functions not found")
            return false
        }
        let connection = unsafeBitCast(connectionSymbol, to: DefaultConnection.self)()
        let setProperty = unsafeBitCast(setSymbol, to: SetConnectionProperty.self)
        let error = setProperty(connection, connection, "SetsCursorInBackground" as CFString, true as CFBoolean)
        guard error == 0 else {
            Self.logger.error("Pointer hide unavailable: SetsCursorInBackground error \(error)")
            return false
        }
        backgroundAllowed = true
        return true
    }
}
