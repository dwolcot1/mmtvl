import Foundation
import os

/// M24 (D70): the glue between the state file `whats-new-state.json`, the bundled notes, the updater's status and
/// the router. It decides what is due (L5, L10, L11, U-B) and records the router's answers (L6, L7). It never
/// installs anything: Update Now's answer arrives before the PIN is asked, and only `AppRouter.onInstallUpdate`
/// installs. Logs versions and counts only, never a note's text (category `Updater`).
final class WhatsNewController {
    private static let logger = Logger(subsystem: "dev.mmtvl.launcher", category: "Updater")

    /// Something due changed: AppDelegate passes it on to the router (pending, withdraw, may be due).
    var onChange: () -> Void = {}

    private let catalog: WhatsNewCatalog
    private let stateFile: JSONConfigFile<WhatsNewState>
    private let installed: AppVersion
    private let hadSettings: Bool
    /// The file as read by `start`, then as changed by this run (also when a save failed).
    private(set) var state = WhatsNewState()
    /// Nothing is due, and nothing is read or written, before `start` (the preview, L14, never starts it).
    private var started = false
    /// L5: the after-update notes waiting for OK.
    private var pendingNotes: ReleaseNotes?
    private var status: UpdateStatus = .idle(lastChecked: nil)
    /// What `onChange` last reported, so it fires only when something due changes (not on each download tick).
    private var lastReported: (due: UpdatePrompt.Kind?, offered: Bool)?

    init(catalog: WhatsNewCatalog, stateFile: JSONConfigFile<WhatsNewState>, installed: AppVersion, hadSettings: Bool) {
        self.catalog = catalog
        self.stateFile = stateFile
        self.installed = installed
        self.hadSettings = hadSettings
    }

    /// At launch, once: reads the file (a missing one is written empty, a corrupt one moved to `.bak`), then L5.
    /// Saves the state when it only marks (the notes' OK saves the rest).
    func start() {
        guard !started else { return }
        started = true
        state = stateFile.load()
        switch WhatsNewPolicy.atLaunch(state: state, installed: installed.version, catalog: catalog,
                                       hadSettings: hadSettings) {
        case .show(let notes):
            pendingNotes = notes
            Self.logger.notice(
                "What's New: \(notes.version, privacy: .public) due (after the update, \(notes.items.count) notes)")
        case .markSeen:
            state.seenVersion = installed.version
            save()
            Self.logger.info("What's New: \(self.installed.version, privacy: .public) marked as seen")
        case .nothing:
            break
        }
        report()
    }

    /// From `SoftwareUpdater.onStatusChange`, and once after `start`.
    func statusChanged(_ status: UpdateStatus) {
        self.status = status
        report()
    }

    /// `AppRouter.updatePromptProvider`: the after-update notes first (L10), then the update popup (L11, U-B).
    func due() -> UpdatePrompt.Kind? {
        guard started else { return nil }
        if let pendingNotes { return .afterUpdate(pendingNotes) }
        if let update = WhatsNewPolicy.updateToPrompt(status: status, state: state) { return .update(update) }
        return nil
    }

    var isPending: Bool { due() != nil }

    /// L11: the updater offers an update (`.available` or `.ready`), answered or not. When it stops, an open update
    /// popup is withdrawn.
    var isUpdateOffered: Bool { Self.offers(status) }

    /// Security review of step 6: Update Now runs after the PIN, by which time the update may no longer be on offer
    /// (a download started, it failed, the feed has none). `SoftwareUpdater.install()` would then start a fresh
    /// user-initiated check answered Install, which the popup never offered; so AppDelegate installs only when this
    /// is true.
    static func offers(_ status: UpdateStatus) -> Bool {
        switch status {
        case .available, .ready: true
        case .off, .idle, .checking, .upToDate, .downloading, .installing, .failed: false
        }
    }

    /// `AppRouter.onUpdatePromptAnswer`: L6, L7 (the answers table). Saves the state. Never installs.
    func answered(_ kind: UpdatePrompt.Kind, _ action: UpdatePromptAction) {
        guard started else { return }
        var new = state
        switch (kind, action) {
        case (.update(let update), .whatsNew):
            new.promptedUpdate = WhatsNewPolicy.key(update)
            // L6: reading the offered version's notes counts as seen, so the after-update popup doesn't repeat them.
            markSeen(update.version, in: &new)
        case (.update(let update), .updateNow), (.update(let update), .later),
             (.updateNotes(let update, _), .updateNow), (.updateNotes(let update, _), .later):
            new.promptedUpdate = WhatsNewPolicy.key(update)
        case (.afterUpdate(let notes), .ok):
            new.seenVersion = notes.version
            if pendingNotes?.version == notes.version { pendingNotes = nil }
        case (.installed(let notes), .ok):
            markSeen(notes.version, in: &new)
        default:
            // Not a combination the router sends.
            return
        }
        if new != state {
            state = new
            save()
        }
        report()
    }

    /// Settings → Software Update → What's New (step 8): the installed version's notes, if the catalog has them.
    var installedNotes: ReleaseNotes? { catalog.notes(for: installed.version) }

    // MARK: Private

    private func markSeen(_ version: String, in state: inout WhatsNewState) {
        if let seen = state.seenVersion, !WhatsNewPolicy.isNewer(version, than: seen) { return }
        state.seenVersion = version
    }

    /// A failed save is logged; the in-memory state still applies for this run.
    private func save() {
        do {
            try stateFile.save(state)
        } catch {
            Self.logger.error(
                "Couldn't save \(WhatsNewState.fileName, privacy: .public): \(error.localizedDescription, privacy: .public)")
        }
    }

    private func report() {
        guard started else { return }
        let now = (due: due(), offered: isUpdateOffered)
        if let lastReported, lastReported.due == now.due, lastReported.offered == now.offered { return }
        lastReported = now
        onChange()
    }
}
