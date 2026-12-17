import Foundation

/// M24 L4 (D70): what the user has seen of What's New, in its own file `whats-new-state.json` (not `settings.json`,
/// which Settings rewrites and the Dev sync copies). Missing keys read as nil.
nonisolated struct WhatsNewState: Equatable, Sendable, Codable {
    static let fileName = "whats-new-state.json"

    /// The newest version whose notes the user has seen.
    var seenVersion: String?
    /// The update the popup was answered for, `"<version>+<build>"` (`WhatsNewPolicy.key`).
    var promptedUpdate: String?

    init(seenVersion: String? = nil, promptedUpdate: String? = nil) {
        self.seenVersion = seenVersion
        self.promptedUpdate = promptedUpdate
    }
}

/// M24: when the after-update notes and the update popup are due. Pure.
nonisolated enum WhatsNewPolicy {
    /// Numeric, component by component ("1.10.0" > "1.9.2"); a missing component is 0 ("1.5" equals "1.5.0");
    /// a component that isn't a number compares as 0.
    static func isNewer(_ version: String, than other: String) -> Bool {
        let lhs = components(version), rhs = components(other)
        for index in 0..<max(lhs.count, rhs.count) {
            let a = index < lhs.count ? lhs[index] : 0
            let b = index < rhs.count ? rhs[index] : 0
            if a != b { return a > b }
        }
        return false
    }

    private static func components(_ version: String) -> [Int] {
        version.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) ?? 0 }
    }

    enum LaunchDecision: Equatable, Sendable {
        /// Show the after-update notes.
        case show(ReleaseNotes)
        /// Set `seenVersion` to the installed version quietly.
        case markSeen
        /// Leave the state as it is.
        case nothing
    }

    /// L5. `hadSettings`: `settings.json` existed before this launch read it (F13), which tells a fresh install
    /// (marked quietly) from an upgrade from a build before M24 (shows the notes) when there's no state yet.
    static func atLaunch(state: WhatsNewState, installed: String, catalog: WhatsNewCatalog,
                         hadSettings: Bool) -> LaunchDecision {
        if let seen = state.seenVersion {
            // A rollback, or the same version with a new build: nothing, state unchanged.
            guard isNewer(installed, than: seen) else { return .nothing }
        } else if !hadSettings {
            return .markSeen
        }
        guard let notes = catalog.notes(for: installed) else { return .markSeen }
        return .show(notes)
    }

    /// U-B: the popup's once-per-update key, `"<version>+<build>"`. The notes aren't part of it.
    static func key(_ update: AvailableUpdate) -> String {
        "\(update.version)+\(update.build)"
    }

    /// L11, U-B, U-C: the update to prompt for, or nil. Only `.available` and `.ready` (never while downloading or
    /// installing), and only when the popup hasn't been answered for this update, whatever the automatic mode.
    static func updateToPrompt(status: UpdateStatus, state: WhatsNewState) -> AvailableUpdate? {
        switch status {
        case .available(let update), .ready(let update):
            key(update) == state.promptedUpdate ? nil : update
        case .off, .idle, .checking, .upToDate, .downloading, .installing, .failed:
            nil
        }
    }
}
