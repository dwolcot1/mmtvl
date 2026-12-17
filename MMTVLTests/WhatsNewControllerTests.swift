import Foundation
import Testing
@testable import MMTVL

/// M24 step 7: `WhatsNewController` with a state file in a temp directory: the launch decisions end to end (L5),
/// the after-update notes before the update popup (L10), the answers table (L6, L7), and `onChange` (L11).
struct WhatsNewControllerTests {
    private let notes150 = ReleaseNotes(version: "1.5.0", items: ["Five."])
    private let notes160 = ReleaseNotes(version: "1.6.0", items: ["Six.", "Six again."])
    private var catalog: WhatsNewCatalog { WhatsNewCatalog(releases: [notes160, notes150]) }
    private let directory = FileManager.default.temporaryDirectory
        .appending(path: "WhatsNewControllerTests-\(UUID().uuidString)")

    private var stateFile: JSONConfigFile<WhatsNewState> {
        JSONConfigFile(url: directory.appending(path: WhatsNewState.fileName), defaultValue: WhatsNewState())
    }

    private var update160: AvailableUpdate { AvailableUpdate(version: "1.6.0", build: "62", notes: notes160) }

    private func controller(installed: String = "1.5.0", hadSettings: Bool = true,
                            state: WhatsNewState? = nil) throws -> WhatsNewController {
        if let state { try stateFile.save(state) }
        return WhatsNewController(catalog: catalog, stateFile: stateFile,
                                  installed: AppVersion(version: installed, build: "61"), hadSettings: hadSettings)
    }

    private func saved() throws -> WhatsNewState {
        try JSONDecoder().decode(WhatsNewState.self, from: Data(contentsOf: stateFile.url))
    }

    private func cleanUp() { try? FileManager.default.removeItem(at: directory) }

    // MARK: Launch (L5)

    @Test func freshInstallMarksSeenAndSaves() throws {
        defer { cleanUp() }
        let whatsNew = try controller(hadSettings: false)
        whatsNew.start()
        #expect(whatsNew.due() == nil)
        #expect(!whatsNew.isPending)
        #expect(try saved() == WhatsNewState(seenVersion: "1.5.0"))
    }

    @Test func upgradeFromBeforeM24ShowsNotes() throws {
        defer { cleanUp() }
        let whatsNew = try controller(hadSettings: true)
        whatsNew.start()
        #expect(whatsNew.due() == .afterUpdate(notes150))
        #expect(whatsNew.isPending)
        // Nothing is marked until OK: a missing file is written empty.
        #expect(try saved() == WhatsNewState())
    }

    @Test func newerVersionShowsNotes() throws {
        defer { cleanUp() }
        let whatsNew = try controller(installed: "1.6.0", state: WhatsNewState(seenVersion: "1.5.0"))
        whatsNew.start()
        #expect(whatsNew.due() == .afterUpdate(notes160))
    }

    @Test func sameVersionShowsNothingAndKeepsState() throws {
        defer { cleanUp() }
        let state = WhatsNewState(seenVersion: "1.5.0", promptedUpdate: "1.5.0+60")
        let whatsNew = try controller(installed: "1.5.0", state: state)
        whatsNew.start()
        #expect(whatsNew.due() == nil)
        #expect(try saved() == state)
    }

    @Test func rollbackShowsNothingAndKeepsState() throws {
        defer { cleanUp() }
        let state = WhatsNewState(seenVersion: "1.6.0")
        let whatsNew = try controller(installed: "1.5.0", state: state)
        whatsNew.start()
        #expect(whatsNew.due() == nil)
        #expect(try saved() == state)
    }

    @Test func noNotesForInstalledMarksSeen() throws {
        defer { cleanUp() }
        let whatsNew = try controller(installed: "1.7.0", state: WhatsNewState(seenVersion: "1.6.0"))
        whatsNew.start()
        #expect(whatsNew.due() == nil)
        #expect(try saved().seenVersion == "1.7.0")
    }

    @Test func nothingBeforeStart() throws {
        defer { cleanUp() }
        let whatsNew = try controller(hadSettings: true)
        var changes = 0
        whatsNew.onChange = { changes += 1 }
        whatsNew.statusChanged(.available(update160))
        whatsNew.answered(.update(update160), .later)
        #expect(whatsNew.due() == nil)
        #expect(changes == 0)
        // The preview (L14) never starts it: no file is written.
        #expect(!FileManager.default.fileExists(atPath: stateFile.url.path))
        // Settings' row works without a start.
        #expect(whatsNew.installedNotes == notes150)
    }

    // MARK: Order (L10, L11)

    @Test func afterUpdateNotesComeBeforeTheUpdatePopup() throws {
        defer { cleanUp() }
        let whatsNew = try controller(hadSettings: true)
        whatsNew.start()
        whatsNew.statusChanged(.available(update160))
        #expect(whatsNew.due() == .afterUpdate(notes150))
        whatsNew.answered(.afterUpdate(notes150), .ok)
        #expect(whatsNew.due() == .update(update160))
    }

    @Test func updatePopupForAvailableAndReadyOnly() throws {
        defer { cleanUp() }
        let whatsNew = try controller(state: WhatsNewState(seenVersion: "1.5.0"))
        whatsNew.start()
        whatsNew.statusChanged(.available(update160))
        #expect(whatsNew.due() == .update(update160))
        whatsNew.statusChanged(.downloading(update160, fraction: 0.5))
        #expect(whatsNew.due() == nil)
        #expect(!whatsNew.isUpdateOffered)
        whatsNew.statusChanged(.installing(update160))
        #expect(whatsNew.due() == nil)
        whatsNew.statusChanged(.ready(update160))
        #expect(whatsNew.due() == .update(update160))
        #expect(whatsNew.isUpdateOffered)
    }

    @Test func offersOnlyAvailableAndReady() {
        let update = AvailableUpdate(version: "1.6.0", build: "62")
        #expect(WhatsNewController.offers(.available(update)))
        #expect(WhatsNewController.offers(.ready(update)))
        #expect(!WhatsNewController.offers(.downloading(update, fraction: nil)))
        #expect(!WhatsNewController.offers(.installing(update)))
        #expect(!WhatsNewController.offers(.checking))
        #expect(!WhatsNewController.offers(.idle(lastChecked: nil)))
        #expect(!WhatsNewController.offers(.upToDate(lastChecked: Date())))
        #expect(!WhatsNewController.offers(.failed(.checkFailed)))
        #expect(!WhatsNewController.offers(.off(.developmentBuild)))
    }

    // MARK: Answers (the table)

    @Test func whatsNewMarksPromptedAndSeen() throws {
        defer { cleanUp() }
        let whatsNew = try controller(state: WhatsNewState(seenVersion: "1.5.0"))
        whatsNew.start()
        whatsNew.statusChanged(.available(update160))
        whatsNew.answered(.update(update160), .whatsNew)
        #expect(try saved() == WhatsNewState(seenVersion: "1.6.0", promptedUpdate: "1.6.0+62"))
        #expect(whatsNew.due() == nil)
    }

    @Test func whatsNewDoesNotLowerSeenVersion() throws {
        defer { cleanUp() }
        let whatsNew = try controller(installed: "1.7.0", state: WhatsNewState(seenVersion: "1.7.0"))
        whatsNew.start()
        let older = AvailableUpdate(version: "1.6.0", build: "62", notes: notes160)
        whatsNew.answered(.update(older), .whatsNew)
        #expect(try saved() == WhatsNewState(seenVersion: "1.7.0", promptedUpdate: "1.6.0+62"))
    }

    @Test(arguments: [UpdatePromptAction.updateNow, .later])
    func updateNowAndLaterMarkPromptedOnly(action: UpdatePromptAction) throws {
        defer { cleanUp() }
        let whatsNew = try controller(state: WhatsNewState(seenVersion: "1.5.0"))
        whatsNew.start()
        whatsNew.statusChanged(.ready(update160))
        whatsNew.answered(.update(update160), action)
        #expect(try saved() == WhatsNewState(seenVersion: "1.5.0", promptedUpdate: "1.6.0+62"))
        #expect(whatsNew.due() == nil)
    }

    @Test(arguments: [UpdatePromptAction.updateNow, .later])
    func answersFromTheNotesMarkPrompted(action: UpdatePromptAction) throws {
        defer { cleanUp() }
        let whatsNew = try controller(state: WhatsNewState(seenVersion: "1.6.0"))
        whatsNew.start()
        whatsNew.answered(.updateNotes(update160, notes160), action)
        #expect(try saved() == WhatsNewState(seenVersion: "1.6.0", promptedUpdate: "1.6.0+62"))
    }

    @Test func afterUpdateOKMarksSeenAndClearsTheNotes() throws {
        defer { cleanUp() }
        let whatsNew = try controller(installed: "1.6.0", state: WhatsNewState(seenVersion: "1.5.0"))
        whatsNew.start()
        whatsNew.answered(.afterUpdate(notes160), .ok)
        #expect(try saved().seenVersion == "1.6.0")
        #expect(whatsNew.due() == nil)
    }

    @Test func installedOKMarksSeenOnlyIfNewer() throws {
        defer { cleanUp() }
        let whatsNew = try controller(installed: "1.6.0", state: WhatsNewState(seenVersion: "1.5.0"))
        whatsNew.start()
        whatsNew.answered(.installed(notes160), .ok)
        #expect(try saved().seenVersion == "1.6.0")
        whatsNew.answered(.installed(notes150), .ok)
        #expect(try saved().seenVersion == "1.6.0")
    }

    @Test func installedOKSetsSeenWhenNoneYet() throws {
        defer { cleanUp() }
        let whatsNew = try controller(hadSettings: true)
        whatsNew.start()
        whatsNew.answered(.installed(notes150), .ok)
        #expect(try saved().seenVersion == "1.5.0")
    }

    /// L6: reading What's New for 1.6.0 on 1.5.0, then running 1.6.0: no after-update popup.
    @Test func whatsNewBeforeTheUpdateMeansNothingAfterIt() throws {
        defer { cleanUp() }
        let before = try controller(installed: "1.5.0", state: WhatsNewState(seenVersion: "1.5.0"))
        before.start()
        before.statusChanged(.available(update160))
        before.answered(.update(update160), .whatsNew)

        let after = try controller(installed: "1.6.0")
        after.start()
        #expect(after.due() == nil)
    }

    @Test func stateSurvivesANewController() throws {
        defer { cleanUp() }
        let first = try controller(state: WhatsNewState(seenVersion: "1.5.0"))
        first.start()
        first.statusChanged(.available(update160))
        first.answered(.update(update160), .later)

        let second = try controller()
        second.start()
        second.statusChanged(.available(update160))
        #expect(second.due() == nil)
        // A new build of the same version is a new update (U-B).
        let rebuilt = AvailableUpdate(version: "1.6.0", build: "63")
        second.statusChanged(.available(rebuilt))
        #expect(second.due() == .update(rebuilt))
    }

    /// The controller never installs: an answer only changes the state (the router's `onInstallUpdate` installs).
    @Test func updateNowAnswerOnlyChangesState() throws {
        defer { cleanUp() }
        let whatsNew = try controller(state: WhatsNewState(seenVersion: "1.5.0"))
        whatsNew.start()
        whatsNew.statusChanged(.ready(update160))
        whatsNew.answered(.update(update160), .updateNow)
        #expect(whatsNew.isUpdateOffered)
        #expect(try saved().promptedUpdate == "1.6.0+62")
    }

    @Test func failedSaveKeepsTheStateInMemory() throws {
        defer { cleanUp() }
        // The state file's folder is a file, so every save fails.
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let blocker = directory.appending(path: "blocker")
        try Data().write(to: blocker)
        let file = JSONConfigFile(url: blocker.appending(path: WhatsNewState.fileName), defaultValue: WhatsNewState())
        let whatsNew = WhatsNewController(catalog: catalog, stateFile: file,
                                          installed: AppVersion(version: "1.5.0", build: "61"), hadSettings: false)
        whatsNew.start()
        #expect(whatsNew.state.seenVersion == "1.5.0")
        whatsNew.statusChanged(.available(update160))
        whatsNew.answered(.update(update160), .later)
        #expect(whatsNew.state.promptedUpdate == "1.6.0+62")
        #expect(whatsNew.due() == nil)
    }

    // MARK: onChange

    @Test func onChangeFollowsWhatIsDue() throws {
        defer { cleanUp() }
        let whatsNew = try controller(state: WhatsNewState(seenVersion: "1.5.0"))
        var changes = 0
        whatsNew.onChange = { changes += 1 }
        whatsNew.start()
        #expect(changes == 1)
        whatsNew.statusChanged(.available(update160))
        #expect(changes == 2)
        // The same update again, or download progress, changes nothing due.
        whatsNew.statusChanged(.available(update160))
        #expect(changes == 2)
    }

    @Test func leavingAvailableCallsOnChange() throws {
        defer { cleanUp() }
        let whatsNew = try controller(state: WhatsNewState(seenVersion: "1.5.0"))
        var offered: [Bool] = []
        whatsNew.onChange = { [unowned whatsNew] in offered.append(whatsNew.isUpdateOffered) }
        whatsNew.start()
        whatsNew.statusChanged(.available(update160))
        whatsNew.statusChanged(.downloading(update160, fraction: nil))
        whatsNew.statusChanged(.downloading(update160, fraction: 0.4))
        whatsNew.statusChanged(.downloading(update160, fraction: 0.8))
        #expect(offered == [false, true, false])
    }

    @Test func leavingAvailableAfterAnAnswerStillCallsOnChange() throws {
        defer { cleanUp() }
        let whatsNew = try controller(state: WhatsNewState(seenVersion: "1.5.0"))
        whatsNew.start()
        whatsNew.statusChanged(.available(update160))
        whatsNew.answered(.update(update160), .whatsNew)
        var changes = 0
        whatsNew.onChange = { changes += 1 }
        // Nothing due before or after, but the offer ended: the open notes panel must be withdrawn.
        whatsNew.statusChanged(.downloading(update160, fraction: nil))
        #expect(changes == 1)
    }

    @Test func installedNotesFollowTheCatalog() throws {
        defer { cleanUp() }
        #expect(try controller(installed: "1.6.0").installedNotes == notes160)
        #expect(try controller(installed: "1.9.0").installedNotes == nil)
    }
}
