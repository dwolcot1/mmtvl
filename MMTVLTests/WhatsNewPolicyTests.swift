import Foundation
import Testing
@testable import MMTVL

/// M24 L4, L5, L11, U-B, U-C: the state file and when the notes and the update popup are due.
struct WhatsNewPolicyTests {
    private let notes150 = ReleaseNotes(version: "1.5.0", items: ["Five."])
    private let notes160 = ReleaseNotes(version: "1.6.0", items: ["Six."])
    private var catalog: WhatsNewCatalog { WhatsNewCatalog(releases: [notes160, notes150]) }

    private func update(_ version: String, _ build: String, notes: ReleaseNotes? = nil) -> AvailableUpdate {
        AvailableUpdate(version: version, build: build, notes: notes)
    }

    // MARK: isNewer

    @Test func isNewerComparesNumbers() {
        #expect(WhatsNewPolicy.isNewer("1.10.0", than: "1.9.2"))
        #expect(!WhatsNewPolicy.isNewer("1.9.2", than: "1.10.0"))
        #expect(WhatsNewPolicy.isNewer("2.0", than: "1.99.99"))
        #expect(WhatsNewPolicy.isNewer("1.5.1", than: "1.5"))
        #expect(!WhatsNewPolicy.isNewer("1.5.0", than: "1.5.0"))
    }

    @Test func isNewerMissingComponentIsZero() {
        #expect(!WhatsNewPolicy.isNewer("1.5", than: "1.5.0"))
        #expect(!WhatsNewPolicy.isNewer("1.5.0", than: "1.5"))
    }

    @Test func isNewerJunkComparesAsZero() {
        #expect(!WhatsNewPolicy.isNewer("junk", than: "0"))
        #expect(!WhatsNewPolicy.isNewer("", than: "0.0"))
        #expect(WhatsNewPolicy.isNewer("1.5.0", than: "junk"))
        #expect(!WhatsNewPolicy.isNewer("1.x.9", than: "1.0.9"))
        #expect(WhatsNewPolicy.isNewer("1.6.beta", than: "1.5.9"))
        #expect(!WhatsNewPolicy.isNewer("1..1", than: "1.0.1"))
    }

    // MARK: atLaunch (L5)

    @Test func freshInstallMarksSeen() {
        let decision = WhatsNewPolicy.atLaunch(state: WhatsNewState(), installed: "1.5.0", catalog: catalog,
                                               hadSettings: false)
        #expect(decision == .markSeen)
    }

    @Test func upgradeFromBeforeM24ShowsNotes() {
        let decision = WhatsNewPolicy.atLaunch(state: WhatsNewState(), installed: "1.5.0", catalog: catalog,
                                               hadSettings: true)
        #expect(decision == .show(notes150))
    }

    @Test func newerVersionShowsNotes() {
        let state = WhatsNewState(seenVersion: "1.5.0", promptedUpdate: "1.6.0+62")
        let decision = WhatsNewPolicy.atLaunch(state: state, installed: "1.6.0", catalog: catalog, hadSettings: true)
        #expect(decision == .show(notes160))
        // hadSettings only matters without a state.
        #expect(WhatsNewPolicy.atLaunch(state: state, installed: "1.6.0", catalog: catalog, hadSettings: false)
                == .show(notes160))
    }

    @Test func sameVersionNewBuildShowsNothing() {
        let state = WhatsNewState(seenVersion: "1.6.0")
        #expect(WhatsNewPolicy.atLaunch(state: state, installed: "1.6.0", catalog: catalog, hadSettings: true)
                == .nothing)
        #expect(WhatsNewPolicy.atLaunch(state: WhatsNewState(seenVersion: "1.6"), installed: "1.6.0",
                                        catalog: catalog, hadSettings: true) == .nothing)
    }

    @Test func rollbackShowsNothingAndKeepsState() {
        let state = WhatsNewState(seenVersion: "1.6.0", promptedUpdate: "1.7.0+70")
        // The policy never edits the state; `.nothing` tells the caller to leave the file alone.
        #expect(WhatsNewPolicy.atLaunch(state: state, installed: "1.5.0", catalog: catalog, hadSettings: true)
                == .nothing)
        #expect(state == WhatsNewState(seenVersion: "1.6.0", promptedUpdate: "1.7.0+70"))
    }

    @Test func noNotesForInstalledMarksSeen() {
        #expect(WhatsNewPolicy.atLaunch(state: WhatsNewState(seenVersion: "1.5.0"), installed: "1.6.1",
                                        catalog: catalog, hadSettings: true) == .markSeen)
        #expect(WhatsNewPolicy.atLaunch(state: WhatsNewState(), installed: "1.6.1", catalog: catalog,
                                        hadSettings: true) == .markSeen)
        #expect(WhatsNewPolicy.atLaunch(state: WhatsNewState(), installed: "1.5.0", catalog: .empty,
                                        hadSettings: true) == .markSeen)
    }

    // MARK: The update popup (L11, U-B, U-C)

    @Test func keyIsVersionPlusBuildWithoutNotes() {
        #expect(WhatsNewPolicy.key(update("1.6.0", "62")) == "1.6.0+62")
        #expect(WhatsNewPolicy.key(update("1.6.0", "62", notes: notes160)) == "1.6.0+62")
    }

    @Test func promptsForAvailableAndReady() {
        let offered = update("1.6.0", "62", notes: notes160)
        #expect(WhatsNewPolicy.updateToPrompt(status: .available(offered), state: WhatsNewState()) == offered)
        #expect(WhatsNewPolicy.updateToPrompt(status: .ready(offered), state: WhatsNewState()) == offered)
        // Another update's key doesn't stop it.
        let state = WhatsNewState(promptedUpdate: "1.5.9+60")
        #expect(WhatsNewPolicy.updateToPrompt(status: .available(offered), state: state) == offered)
    }

    @Test func neverWhileDownloadingOrInstalling() {
        let offered = update("1.6.0", "62")
        let state = WhatsNewState()
        let statuses: [UpdateStatus] = [
            .downloading(offered, fraction: nil), .downloading(offered, fraction: 0.5), .installing(offered),
            .off(.devVariant), .off(.developmentBuild), .off(.windowed), .idle(lastChecked: nil),
            .idle(lastChecked: Date()), .checking, .upToDate(lastChecked: Date()),
            .failed(.checkFailed), .failed(.installFailed),
        ]
        for status in statuses {
            #expect(WhatsNewPolicy.updateToPrompt(status: status, state: state) == nil, "\(status)")
        }
    }

    @Test func oncePerUpdateKey() {
        let first = update("1.6.0", "62", notes: notes160)
        let answered = WhatsNewState(promptedUpdate: WhatsNewPolicy.key(first))
        #expect(WhatsNewPolicy.updateToPrompt(status: .available(first), state: answered) == nil)
        #expect(WhatsNewPolicy.updateToPrompt(status: .ready(first), state: answered) == nil)
        // The same update with other notes is still the same update.
        #expect(WhatsNewPolicy.updateToPrompt(status: .available(update("1.6.0", "62")), state: answered) == nil)
        // Same version, new build: prompts again.
        let rebuilt = update("1.6.0", "63")
        #expect(WhatsNewPolicy.updateToPrompt(status: .available(rebuilt), state: answered) == rebuilt)
    }

    @Test(arguments: AutomaticUpdates.allCases)
    func promptsInEveryAutomaticMode(_ mode: AutomaticUpdates) {
        // Off leaves the update `.available`; When Idle and At Night download it to `.ready` (and offer it as
        // `.available` before that). The popup doesn't depend on the mode (U-C).
        let offered = update("1.6.0", "62")
        let statuses: [UpdateStatus] = mode == .off ? [.available(offered)] : [.available(offered), .ready(offered)]
        for status in statuses {
            #expect(WhatsNewPolicy.updateToPrompt(status: status, state: WhatsNewState()) == offered,
                    "\(mode.rawValue) \(status)")
        }
    }

    // MARK: The state file (L4)

    @Test func stateRoundTripsAndMissingKeysAreNil() throws {
        let state = WhatsNewState(seenVersion: "1.5.0", promptedUpdate: "1.6.0+62")
        let data = try JSONEncoder().encode(state)
        #expect(try JSONDecoder().decode(WhatsNewState.self, from: data) == state)
        #expect(try JSONDecoder().decode(WhatsNewState.self, from: Data("{}".utf8)) == WhatsNewState())
        #expect(WhatsNewState.fileName == "whats-new-state.json")
    }
}
