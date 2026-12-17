import Foundation

/// What a row of the update popup or the What's New panel does (M24, D70).
nonisolated enum UpdatePromptAction: String, Hashable, Sendable {
    case whatsNew, updateNow, later, ok
}

/// M24 (D70, U-A, L12): the update popup and the What's New panel. Pure, like `PowerMenu`. Up/Down move (clamped),
/// Select chooses, Back and Menu close (from the notes opened by What's New, they go back to the update popup).
///
/// `title` and `subtitle` are built by interpolation only and hold feed text (the version) unfiltered: draw them
/// with `Text(verbatim:)`, never as Markdown, a `LocalizedStringKey` or an `AttributedString`. The same goes for
/// `notes`.
nonisolated struct UpdatePrompt: Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        /// An update was found. Rows: What's New (only with notes), Update Now, Later.
        case update(AvailableUpdate)
        /// The update's notes, opened by What's New. Rows: Update Now, Later; Back goes to `.update`.
        case updateNotes(AvailableUpdate, ReleaseNotes)
        /// The installed version's notes after an update. Row: OK.
        case afterUpdate(ReleaseNotes)
        /// The installed version's notes, from Settings → Software Update → What's New. Row: OK.
        case installed(ReleaseNotes)
    }

    struct Item: Identifiable, Equatable, Sendable {
        var action: UpdatePromptAction
        var title: String
        var id: UpdatePromptAction { action }
    }

    enum Outcome: Equatable, Sendable { case none, close, back, choose(UpdatePromptAction) }

    static let whatsNewItem = Item(action: .whatsNew, title: "What's New")
    static let updateNowItem = Item(action: .updateNow, title: "Update Now")
    static let laterItem = Item(action: .later, title: "Later")
    static let okItem = Item(action: .ok, title: "OK")

    let kind: Kind
    let items: [Item]
    private(set) var focusedIndex = 0
    /// "Update Available" / "What's New in MMTVL 1.6.0".
    var title: String
    /// "MMTVL 1.6.0" (with " (Build 62)" when the version equals the installed one) for `.update`; else nil.
    var subtitle: String?
    /// The bullet lines; empty for `.update`.
    var notes: [String]

    var focusedItem: Item { items[focusedIndex] }

    init(_ kind: Kind, installedVersion: String) {
        self.kind = kind
        switch kind {
        case .update(let update):
            let hasNotes = !(update.notes?.items.isEmpty ?? true)
            items = (hasNotes ? [Self.whatsNewItem] : []) + [Self.updateNowItem, Self.laterItem]
            title = "Update Available"
            subtitle = update.version == installedVersion
                ? "MMTVL \(update.version) (Build \(update.build))"
                : "MMTVL \(update.version)"
            notes = []
        case .updateNotes(let update, let releaseNotes):
            items = [Self.updateNowItem, Self.laterItem]
            title = "What's New in MMTVL \(update.version)"
            subtitle = nil
            notes = releaseNotes.items
        case .afterUpdate(let releaseNotes), .installed(let releaseNotes):
            items = [Self.okItem]
            title = "What's New in MMTVL \(releaseNotes.version)"
            subtitle = nil
            notes = releaseNotes.items
        }
        // L9: What's New when there is one, else Later or OK; never Update Now by default.
        focusedIndex = items.firstIndex { $0.action == .whatsNew }
            ?? items.firstIndex { $0.action == .later }
            ?? 0
    }

    mutating func handle(_ command: RemoteCommand) -> Outcome {
        switch command {
        case .up, .down:
            focusedIndex = min(max(focusedIndex + (command == .up ? -1 : 1), 0), items.count - 1)
            return .none
        case .select:
            return .choose(focusedItem.action)
        case .back, .menu:
            if case .updateNotes = kind { return .back }
            return .close
        case .left, .right, .playPause, .fastForward, .rewind, .channelUp, .channelDown, .home,
             .volumeUp, .volumeDown, .mute, .power, .powerMenu:
            return .none
        }
    }

    /// A click on a row.
    mutating func choose(index: Int) -> Outcome {
        guard items.indices.contains(index) else { return .none }
        focusedIndex = index
        return handle(.select)
    }

    /// Hover.
    mutating func focus(index: Int) {
        guard items.indices.contains(index) else { return }
        focusedIndex = index
    }
}
