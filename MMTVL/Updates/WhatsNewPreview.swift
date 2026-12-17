#if DEBUG || MMTVL_DEV
import Foundation

/// M24 L14 (Debug and MMTVL Dev builds only): `-whatsNewPreview update|updateNoNotes|notes|afterUpdate` shows the
/// update popup or the What's New panel on the home screen, in `-windowed` mode too, since the updater is off there.
/// It shows sample notes (`afterUpdate`: the bundled notes for the installed version), Update Now only logs, and
/// it writes no state.
///
/// For screenshots: `-whatsNewPreviewNotes longest|shortest` swaps the notes for six notes of 140 characters or one
/// short note (every state, `afterUpdate` too), `-whatsNewPreviewPIN YES` shows Update Now's lock, and
/// `-whatsNewPreviewGlass <style>` (`clear`, `solid`, …) draws the screen in that Glass style without saving it.
enum WhatsNewPreview {
    enum State: String, CaseIterable, Sendable {
        case update, updateNoNotes, notes, afterUpdate
    }

    enum NotesLength: String, CaseIterable, Sendable {
        case longest, shortest
    }

    /// The `-whatsNewPreview` argument, if it names a state.
    static var requested: State? {
        UserDefaults.standard.string(forKey: "whatsNewPreview").flatMap(State.init(rawValue:))
    }

    static var requestedLength: NotesLength? {
        UserDefaults.standard.string(forKey: "whatsNewPreviewNotes").flatMap(NotesLength.init(rawValue:))
    }

    static var showsPINLock: Bool { UserDefaults.standard.bool(forKey: "whatsNewPreviewPIN") }

    static var requestedGlassStyle: GlassStyle? {
        UserDefaults.standard.string(forKey: "whatsNewPreviewGlass").flatMap(GlassStyle.init(rawValue:))
    }

    static let version = "1.6.0"
    static let build = "62"

    /// A typical entry: three short sentences.
    static let sampleItems = [
        "Sample note: a popup on the Home Screen now tells you when an update is available.",
        "Sample note: What's New shows a short list of what changed.",
        "Sample note: a third line, to show the list.",
    ]

    /// The longest entry the rules allow (`ReleaseNotes.maxItems` notes of `maxItemLength` characters, L2).
    static let longestItems = [
        "Live TV now remembers the last channel you watched in each group, so switching between groups and back again is quicker than it was before.",
        "The guide loads faster on large playlists: channels show at once and their programs fill in a moment later, as you scroll down through them.",
        "Security: wrong PINs now lock for longer each time, from one minute up to one hour, on every remote; a correct PIN or a relaunch ends that.",
        "My Teams finds more college games in the guide, including ones whose titles name the schools with initials, nicknames or older spellings.",
        "Plex: Continue Watching on the Home Screen now shows how much time is left, and it refreshes after you stop watching something in Plex HTPC.",
        "Fixed a problem where the menu bar could stay on screen over Plex HTPC after it opened full screen on macOS 27, until the pointer was moved.",
    ]

    static let shortestItems = ["Bug fixes."]

    /// The kind the preview shows.
    static func kind(for state: State, length: NotesLength? = requestedLength) -> UpdatePrompt.Kind {
        let items = switch length {
        case .longest: longestItems
        case .shortest: shortestItems
        case nil: sampleItems
        }
        let sample = ReleaseNotes(version: version, items: items)
        let update = AvailableUpdate(version: version, build: build, notes: sample)
        switch state {
        case .update:
            return .update(update)
        case .updateNoNotes:
            return .update(AvailableUpdate(version: version, build: build))
        case .notes:
            return .updateNotes(update, sample)
        case .afterUpdate:
            let installed = AppVersion.current.version
            if length == nil, let bundled = WhatsNewCatalog.bundled().notes(for: installed) {
                return .afterUpdate(bundled)
            }
            return .afterUpdate(ReleaseNotes(version: installed, items: items))
        }
    }
}
#endif
