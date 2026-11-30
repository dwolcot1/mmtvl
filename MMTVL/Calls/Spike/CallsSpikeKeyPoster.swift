#if DEBUG
import CoreGraphics

/// M16 step 4 spike (throwaway, Debug only; deleted in step 7): types text as unicode key events posted to one
/// process only (`postToPid`), which `SyntheticInput.type` can't (it posts to the HID tap). Chunks come from
/// `SyntheticInput.chunks`, and every event carries `SyntheticInput.marker`, so MMTVL's own input code passes them
/// through. Never logs.
enum CallsSpikeKeyPoster {
    /// How many key events were posted (down and up per chunk).
    static func type(_ text: String, toPid pid: pid_t) -> Int {
        let source = CGEventSource(stateID: .hidSystemState)
        source?.userData = SyntheticInput.marker
        var posted = 0
        for chunk in SyntheticInput.chunks(text) {
            let utf16 = Array(chunk.utf16)
            for down in [true, false] {
                guard let event = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: down) else { continue }
                event.flags = []
                event.keyboardSetUnicodeString(stringLength: utf16.count, unicodeString: utf16)
                event.setIntegerValueField(.eventSourceUserData, value: SyntheticInput.marker)
                event.postToPid(pid)
                posted += 1
            }
        }
        return posted
    }
}
#endif
