import Foundation
import Testing
@testable import MMTVL

/// M24 (D70): the update popup and the What's New panel in the router (step 6). A fake provider stands in for the
/// controller: what it returns is due until it's answered. Nothing is installed: Update Now only counts.
struct UpdatePromptRouterTests {
    final class Recorder {
        var due: UpdatePrompt.Kind?
        var answers: [UpdatePromptAction] = []
        var answeredKinds: [UpdatePrompt.Kind] = []
        var installs = 0
        /// What `onInstallUpdate` answers (false: the update was no longer on offer).
        var installStarts = true
        var toasts: [String] = []
        var powerPresses = 0
        var powerActions: [PowerMenuAction] = []
    }

    /// The presenting clock, advanced by hand (it's `idleNow`, the dimmer's; the advances here stay far below 5 min).
    final class Clock {
        var now = ContinuousClock.now
        func advance(milliseconds: Int) { now += .milliseconds(milliseconds) }
    }

    static let notes = ReleaseNotes(version: "1.6.0", items: ["First note.", "Second note."])
    static let update = AvailableUpdate(version: "1.6.0", build: "62", notes: notes)
    static let updateWithoutNotes = AvailableUpdate(version: "1.6.0", build: "62")
    static let installedNotes = ReleaseNotes(version: "1.5.0", items: ["Installed note."])

    private let youtube = FakeYouTube()

    /// No quiet time and no grace period, unless a test sets them; the provider is wired but nothing is due yet.
    private func makeRouter(pin: String? = nil, pinStore: PINStore? = nil, liveTV: FakeLiveTV = FakeLiveTV(),
                            topShelf: any TopShelfProviding = NoTopShelf()) -> (AppRouter, Recorder) {
        let (settings, _) = makeSettingsModel()
        let router = AppRouter(items: LaunchItem.defaults, launcher: AppLauncher(), settings: settings,
                               youtube: youtube, liveTV: liveTV, pinStore: pinStore ?? .inMemory(pin),
                               tileArt: makeTestTileArt(), topShelf: topShelf)
        let recorder = Recorder()
        router.updatePromptQuiet = .zero
        router.updatePromptGrace = .zero
        router.updatePromptProvider = { recorder.due }
        router.onUpdatePromptAnswer = { [weak router] kind, action in
            recorder.answeredKinds.append(kind)
            recorder.answers.append(action)
            // As the controller does: answered means no longer due.
            recorder.due = nil
            router?.updatePromptPending = false
        }
        router.onInstallUpdate = {
            recorder.installs += 1
            return recorder.installStarts
        }
        router.showToast = { text, _ in recorder.toasts.append(text) }
        router.onPowerButton = { recorder.powerPresses += 1 }
        router.onPowerAction = { recorder.powerActions.append($0) }
        return (router, recorder)
    }

    private func makeDue(_ kind: UpdatePrompt.Kind, _ router: AppRouter, _ recorder: Recorder) {
        recorder.due = kind
        router.updatePromptPending = true
    }

    /// Due and presented at once (the quiet time is zero).
    private func present(_ kind: UpdatePrompt.Kind = .update(update), _ router: AppRouter,
                         _ recorder: Recorder) {
        makeDue(kind, router, recorder)
        router.presentUpdatePromptIfDue()
        #expect(router.updatePrompt?.kind == kind)
    }

    private func useClock(_ router: AppRouter) -> Clock {
        let clock = Clock()
        router.idleNow = { clock.now }
        return clock
    }

    private func enterPIN(_ code: String, _ router: AppRouter) {
        for command in pinCommands(for: code, startRow: router.pinEntry?.pad.row ?? 0) {
            _ = router.handle(command)
        }
    }

    /// Moves the panel's focus to `action` with Down/Up.
    private func focus(_ action: UpdatePromptAction, _ router: AppRouter) {
        let target = try! #require(router.updatePrompt?.items.firstIndex { $0.action == action })
        while let index = router.updatePrompt?.focusedIndex, index != target {
            _ = router.handle(index < target ? .down : .up)
        }
        #expect(router.updatePrompt?.focusedItem.action == action)
    }

    // MARK: Presenting (L9, L11)

    @Test func presentsOnHomeWhenDue() async {
        let (router, recorder) = makeRouter()
        #expect(router.updatePrompt == nil)
        makeDue(.update(Self.update), router, recorder)
        await router.updatePromptTask?.value
        #expect(router.updatePrompt?.kind == .update(Self.update))
        #expect(router.updatePrompt?.focusedItem.action == .whatsNew)
        #expect(router.screen == .home)
        #expect(recorder.answers.isEmpty)
    }

    @Test func nothingDueShowsNothing() {
        let (router, _) = makeRouter()
        router.updatePromptPending = true
        router.presentUpdatePromptIfDue()
        #expect(router.updatePrompt == nil)
    }

    @Test func notOnSettingsLiveTVYouTubeOrThePINScreen() {
        let (router, recorder) = makeRouter(pin: "1357")
        makeDue(.update(Self.update), router, recorder)
        router.openSettings()
        router.presentUpdatePromptIfDue()
        #expect(router.updatePrompt == nil)
        router.goHome()
        router.openLiveTV()
        router.presentUpdatePromptIfDue()
        #expect(router.updatePrompt == nil)
        router.goHome()
        router.openYouTube()
        router.presentUpdatePromptIfDue()
        #expect(router.updatePrompt == nil)
        router.goHome()
        router.requestPIN(.openSettings)
        router.presentUpdatePromptIfDue()
        #expect(router.updatePrompt == nil)
        _ = router.handle(.home)
        router.presentUpdatePromptIfDue()
        #expect(router.updatePrompt?.kind == .update(Self.update))
    }

    @Test func notWhileInactiveOrWithAMenuOpen() {
        let (router, recorder) = makeRouter()
        makeDue(.update(Self.update), router, recorder)
        router.isAppActive = false
        router.presentUpdatePromptIfDue()
        #expect(router.updatePrompt == nil)
        router.isAppActive = true

        router.openPowerMenu()
        router.presentUpdatePromptIfDue()
        #expect(router.updatePrompt == nil)
        router.closePowerMenu()

        #expect(router.handle(.menu))
        #expect(router.tileMenu != nil)
        router.presentUpdatePromptIfDue()
        #expect(router.updatePrompt == nil)
        router.closeTileMenu()

        router.presentUpdatePromptIfDue()
        #expect(router.updatePrompt != nil)
    }

    @Test func notWhileATileMoves() {
        let (router, recorder) = makeRouter()
        #expect(router.handle(.menu))
        #expect(router.tileMenu?.focusedItem.action == .move)
        #expect(router.handle(.select))
        #expect(router.movingTileID == "plex")
        makeDue(.update(Self.update), router, recorder)
        router.presentUpdatePromptIfDue()
        #expect(router.updatePrompt == nil)
        #expect(router.handle(.select))
        #expect(router.movingTileID == nil)
        router.presentUpdatePromptIfDue()
        #expect(router.updatePrompt != nil)
    }

    @Test func notWhileLeavingHome() async {
        let liveTV = FakeLiveTV()
        liveTV.defaultPreviewChannelID = "id:nflnetwork.us"
        let (router, recorder) = makeRouter(liveTV: liveTV)
        router.previewDelay = .zero
        router.homeExitDelay = .seconds(3600)
        _ = router.handle(.right)
        _ = router.handle(.right)
        #expect(router.focusedItem?.id == "iptv")
        _ = router.handle(.select)
        #expect(router.isLeavingHome)
        makeDue(.update(Self.update), router, recorder)
        router.presentUpdatePromptIfDue()
        #expect(router.updatePrompt == nil)
        // Home cancels the exit; the blocker clearing presents it after the (zero) quiet time.
        _ = router.handle(.home)
        #expect(!router.isLeavingHome)
        await router.updatePromptTask?.value
        #expect(router.updatePrompt?.kind == .update(Self.update))
        #expect(liveTV.opens == 0)
    }

    @Test func presentsWhenTheBlockerClears() async {
        let (router, recorder) = makeRouter()
        #expect(router.handle(.menu))
        makeDue(.update(Self.update), router, recorder)
        await router.updatePromptTask?.value
        #expect(router.updatePrompt == nil)
        // Back closes the tile menu; the wait starts again and presents.
        #expect(router.handle(.back))
        #expect(router.tileMenu == nil)
        await router.updatePromptTask?.value
        #expect(router.updatePrompt?.kind == .update(Self.update))

        // Back in front after another app: presents what is due.
        let (other, otherRecorder) = makeRouter()
        other.isAppActive = false
        makeDue(.afterUpdate(Self.installedNotes), other, otherRecorder)
        await other.updatePromptTask?.value
        #expect(other.updatePrompt == nil)
        other.isAppActive = true
        await other.updatePromptTask?.value
        #expect(other.updatePrompt?.kind == .afterUpdate(Self.installedNotes))

        // Back on the home screen from Settings.
        let (third, thirdRecorder) = makeRouter()
        third.openSettings()
        makeDue(.update(Self.update), third, thirdRecorder)
        await third.updatePromptTask?.value
        #expect(third.updatePrompt == nil)
        _ = third.handle(.home)
        await third.updatePromptTask?.value
        #expect(third.updatePrompt?.kind == .update(Self.update))
    }

    @Test func waitsForTheQuietTimeAfterACommand() {
        let (router, recorder) = makeRouter()
        let clock = useClock(router)
        router.updatePromptQuiet = .seconds(3)
        makeDue(.update(Self.update), router, recorder)
        #expect(router.handle(.right))
        clock.advance(milliseconds: 2900)
        router.presentUpdatePromptIfDue()
        #expect(router.updatePrompt == nil)
        // Another press starts the wait again.
        #expect(router.handle(.left))
        clock.advance(milliseconds: 2900)
        router.presentUpdatePromptIfDue()
        #expect(router.updatePrompt == nil)
        clock.advance(milliseconds: 100)
        router.presentUpdatePromptIfDue()
        #expect(router.updatePrompt?.kind == .update(Self.update))
    }

    /// L17: presenting doesn't wake a dimmed screen, and the panel is a still screen.
    @Test func thePanelIsAStillScreenAndDoesntWakeTheDim() {
        let (router, recorder) = makeRouter()
        let clock = Clock()
        router.idleNow = { clock.now }
        router.updateStillness()
        clock.now += .seconds(300)
        router.idleTick()
        #expect(router.idlePhase == .dimmed)
        present(.update(Self.update), router, recorder)
        #expect(router.idlePhase == .dimmed)
        #expect(router.isStillScreen)
        // The first press only wakes; the panel stays.
        router.noteActivity()
        #expect(router.handle(.select))
        #expect(router.idlePhase == .awake)
        #expect(router.updatePrompt?.kind == .update(Self.update))
        #expect(recorder.answers.isEmpty)
    }

    // MARK: Grace period and held keys (L9)

    @Test func ignoresPressesWithinTheGracePeriod() {
        let (router, recorder) = makeRouter()
        let clock = useClock(router)
        router.updatePromptGrace = .milliseconds(500)
        present(.update(Self.update), router, recorder)
        #expect(router.handle(.down))
        #expect(router.handle(.select))
        #expect(router.handle(.back))
        #expect(router.updatePrompt?.kind == .update(Self.update))
        #expect(router.updatePrompt?.focusedItem.action == .whatsNew)
        #expect(recorder.answers.isEmpty)
        // A click within it does nothing either.
        router.chooseUpdatePromptItem(2)
        #expect(router.updatePrompt != nil)
        #expect(recorder.answers.isEmpty)
        clock.advance(milliseconds: 500)
        #expect(router.handle(.back))
        #expect(router.updatePrompt == nil)
        #expect(recorder.answers == [.later])
    }

    /// QA: the grace period never holds Home: it answers and goes home at once.
    @Test func homeWithinTheGracePeriodAnswersAndGoesHome() {
        let (router, recorder) = makeRouter()
        _ = useClock(router)
        router.updatePromptGrace = .milliseconds(500)
        router.startTileID = "iptv"
        present(.update(Self.update), router, recorder)
        #expect(router.handle(.home))
        #expect(router.updatePrompt == nil)
        #expect(recorder.answers == [.later])
        #expect(router.screen == .home)
        #expect(router.focusedItem?.id == "iptv")

        present(.afterUpdate(Self.installedNotes), router, recorder)
        #expect(router.handle(.home))
        #expect(router.updatePrompt == nil)
        #expect(recorder.answers == [.later, .ok])

        // Over Settings: answered, and home.
        router.openSettings()
        router.showWhatsNew(Self.installedNotes)
        #expect(router.updatePrompt != nil)
        #expect(router.handle(.home))
        #expect(router.updatePrompt == nil)
        #expect(recorder.answers == [.later, .ok, .ok])
        #expect(router.screen == .home)
    }

    @Test func heldSelectBackAndMenuRepeatsDoNothing() {
        let (router, recorder) = makeRouter()
        present(.update(Self.update), router, recorder)
        #expect(router.handle(.select, isRepeat: true))
        #expect(router.handle(.back, isRepeat: true))
        #expect(router.handle(.menu, isRepeat: true))
        #expect(router.updatePrompt?.kind == .update(Self.update))
        #expect(recorder.answers.isEmpty)
        // Held arrows still move.
        #expect(router.handle(.down, isRepeat: true))
        #expect(router.updatePrompt?.focusedItem.action == .updateNow)
        #expect(router.handle(.select, isRepeat: true))
        #expect(recorder.installs == 0)
        #expect(router.updatePrompt != nil)
    }

    // MARK: Answers (L6, L7, L12)

    @Test func whatsNewShowsTheNotesAndBackReturnsToTheUpdate() {
        let (router, recorder) = makeRouter()
        present(.update(Self.update), router, recorder)
        #expect(router.handle(.select))
        #expect(router.updatePrompt?.kind == .updateNotes(Self.update, Self.notes))
        #expect(router.updatePrompt?.notes == Self.notes.items)
        #expect(recorder.answers == [.whatsNew])
        #expect(recorder.answeredKinds == [.update(Self.update)])
        #expect(router.handle(.back))
        #expect(router.updatePrompt?.kind == .update(Self.update))
        #expect(router.updatePrompt?.focusedItem.action == .whatsNew)
        #expect(recorder.answers == [.whatsNew])
        // Menu acts like Back: closes it as Later.
        #expect(router.handle(.menu))
        #expect(router.updatePrompt == nil)
        #expect(router.tileMenu == nil)
        #expect(recorder.answers == [.whatsNew, .later])
    }

    @Test func laterAndBackAnswerLater() {
        let (router, recorder) = makeRouter()
        present(.update(Self.update), router, recorder)
        focus(.later, router)
        #expect(router.handle(.select))
        #expect(router.updatePrompt == nil)
        #expect(recorder.answers == [.later])

        present(.update(Self.update), router, recorder)
        #expect(router.handle(.back))
        #expect(router.updatePrompt == nil)
        #expect(recorder.answers == [.later, .later])
        #expect(router.screen == .home)
        #expect(recorder.installs == 0)
    }

    @Test func homeAnswersLaterAndLandsOnTheStartTile() {
        let (router, recorder) = makeRouter()
        router.startTileID = "iptv"
        _ = router.handle(.down)
        #expect(router.focus.position.row == 1)
        present(.update(Self.update), router, recorder)
        #expect(router.handle(.home))
        #expect(router.updatePrompt == nil)
        #expect(recorder.answers == [.later])
        #expect(router.screen == .home)
        #expect(router.focusedItem?.id == "iptv")
        #expect(router.focus.position.row == 0)

        // After-update notes: Home answers OK.
        present(.afterUpdate(Self.installedNotes), router, recorder)
        #expect(router.handle(.home))
        #expect(recorder.answers == [.later, .ok])
        #expect(recorder.answeredKinds.last == .afterUpdate(Self.installedNotes))
    }

    @Test func afterUpdateOKAnswersOK() {
        let (router, recorder) = makeRouter()
        present(.afterUpdate(Self.installedNotes), router, recorder)
        #expect(router.updatePrompt?.items.map(\.action) == [.ok])
        #expect(router.handle(.select))
        #expect(router.updatePrompt == nil)
        #expect(recorder.answers == [.ok])
        #expect(recorder.installs == 0)
    }

    @Test func aScreenChangeClosesWithNoAnswerAndItShowsAgain() {
        let (router, recorder) = makeRouter()
        present(.update(Self.update), router, recorder)
        router.castYouTube(query: nil)
        #expect(router.screen == .youtube)
        #expect(router.updatePrompt == nil)
        #expect(recorder.answers.isEmpty)
        router.goHome()
        router.presentUpdatePromptIfDue()
        #expect(router.updatePrompt?.kind == .update(Self.update))

        // The notes What's New opened, then Live TV from elsewhere: closed, unanswered beyond What's New.
        #expect(router.handle(.select))
        #expect(recorder.answers == [.whatsNew])
        router.openLiveTV()
        #expect(router.updatePrompt == nil)
        #expect(recorder.answers == [.whatsNew])

        // Sent home while on the home screen (the kiosk guard, a power-off): closed, unanswered.
        router.goHome()
        present(.afterUpdate(Self.installedNotes), router, recorder)
        router.goHomeToStartTile()
        #expect(router.updatePrompt == nil)
        #expect(recorder.answers == [.whatsNew])
    }

    // MARK: Update Now and the PIN (L8, L16)

    @Test func updateNowWithoutAPINInstalls() {
        let (router, recorder) = makeRouter()
        present(.update(Self.update), router, recorder)
        #expect(router.updatePromptShowsPINLock == false)
        focus(.updateNow, router)
        #expect(router.handle(.select))
        #expect(router.updatePrompt == nil)
        #expect(recorder.answers == [.updateNow])
        #expect(recorder.installs == 1)
        #expect(recorder.toasts == ["Updating MMTVL. It will restart."])
        #expect(router.screen == .home)
    }

    @Test func updateNowFromTheNotesInstalls() {
        let (router, recorder) = makeRouter()
        present(.update(Self.update), router, recorder)
        #expect(router.handle(.select))
        focus(.updateNow, router)
        #expect(router.handle(.select))
        #expect(recorder.answers == [.whatsNew, .updateNow])
        #expect(recorder.answeredKinds.last == .updateNotes(Self.update, Self.notes))
        #expect(recorder.installs == 1)
    }

    @Test func updateNowWithAPINAsksAndAVerifiedPINInstalls() {
        let (router, recorder) = makeRouter(pin: "1357")
        present(.update(Self.update), router, recorder)
        #expect(router.updatePromptShowsPINLock)
        focus(.updateNow, router)
        #expect(router.handle(.select))
        #expect(router.updatePrompt == nil)
        #expect(router.screen == .pin(.installUpdate))
        #expect(router.pinEntry?.title == "Enter PIN to update MMTVL")
        #expect(recorder.answers == [.updateNow])
        #expect(recorder.installs == 0)
        enterPIN("2468", router)
        #expect(router.screen == .pin(.installUpdate))
        #expect(recorder.installs == 0)
        enterPIN("1357", router)
        #expect(router.screen == .home)
        #expect(recorder.installs == 1)
        #expect(recorder.toasts == ["Updating MMTVL. It will restart."])
    }

    /// Step 7: the update left `.available`/`.ready` while the PIN screen was up, so the hook started nothing: no toast.
    @Test func updateNowWhenTheUpdateIsGoneShowsNoToast() {
        let (router, recorder) = makeRouter(pin: "1357")
        recorder.installStarts = false
        present(.update(Self.update), router, recorder)
        focus(.updateNow, router)
        #expect(router.handle(.select))
        #expect(router.screen == .pin(.installUpdate))
        enterPIN("1357", router)
        #expect(router.screen == .home)
        #expect(recorder.installs == 1)
        #expect(recorder.toasts.isEmpty)
    }

    @Test func cancellingTheUpdatePINGoesHomeWithoutInstalling() {
        let (router, recorder) = makeRouter(pin: "1357")
        present(.update(Self.update), router, recorder)
        focus(.updateNow, router)
        #expect(router.handle(.select))
        #expect(router.screen == .pin(.installUpdate))
        #expect(router.handle(.back))
        #expect(router.screen == .home)
        #expect(router.updatePrompt == nil)
        #expect(recorder.installs == 0)
        #expect(recorder.toasts.isEmpty)
        // Answered: not due again.
        #expect(recorder.answers == [.updateNow])
        router.presentUpdatePromptIfDue()
        #expect(router.updatePrompt == nil)

        // Home on the PIN screen: home, no install.
        present(.update(Self.update), router, recorder)
        focus(.updateNow, router)
        #expect(router.handle(.select))
        #expect(router.handle(.home))
        #expect(router.screen == .home)
        #expect(recorder.installs == 0)
    }

    /// Security focus: a click, hover + Select, a held key or the grace period never reach the install with a PIN set.
    @Test func noPathToUpdateNowAroundThePIN() {
        // A click on Update Now.
        let (router, recorder) = makeRouter(pin: "1357")
        present(.update(Self.update), router, recorder)
        let updateNow = try! #require(router.updatePrompt?.items.firstIndex { $0.action == .updateNow })
        router.chooseUpdatePromptItem(updateNow)
        #expect(router.screen == .pin(.installUpdate))
        #expect(recorder.installs == 0)

        // Hover onto Update Now, then Select (the phone's Select is the same command).
        let (hovered, hoverRecorder) = makeRouter(pin: "1357")
        present(.update(Self.update), hovered, hoverRecorder)
        hovered.pointerLocationAtLastCommand = nil
        hovered.hoverUpdatePromptItem(updateNow)
        #expect(hovered.updatePrompt?.focusedItem.action == .updateNow)
        #expect(hovered.handle(.select))
        #expect(hovered.screen == .pin(.installUpdate))
        #expect(hoverRecorder.installs == 0)
        // A held Select's repeats on the PIN screen don't verify anything.
        #expect(hovered.handle(.select, isRepeat: true))
        #expect(hovered.screen == .pin(.installUpdate))
        #expect(hoverRecorder.installs == 0)

        // Within the grace period: nothing at all; after it, still the PIN.
        let (graced, graceRecorder) = makeRouter(pin: "1357")
        let clock = useClock(graced)
        graced.updatePromptGrace = .milliseconds(500)
        present(.update(Self.update), graced, graceRecorder)
        graced.chooseUpdatePromptItem(updateNow)
        #expect(graced.updatePrompt != nil)
        #expect(graced.screen == .home)
        clock.advance(milliseconds: 500)
        graced.chooseUpdatePromptItem(updateNow)
        #expect(graced.screen == .pin(.installUpdate))
        #expect(graceRecorder.installs == 0)
    }

    /// The PIN lockout applies to Update Now as to every purpose.
    @Test func theLockoutAppliesToUpdateNow() {
        let (router, recorder) = makeRouter(pin: "1357")
        present(.update(Self.update), router, recorder)
        focus(.updateNow, router)
        #expect(router.handle(.select))
        for _ in 0..<5 { enterPIN("2468", router) }
        #expect(router.pinEntry?.message?.hasPrefix("Too many tries") == true)
        enterPIN("1357", router)
        #expect(router.screen == .pin(.installUpdate))
        #expect(recorder.installs == 0)
    }

    /// Security review: the PIN is read when Update Now is chosen, not when the panel opened.
    @Test func pinSetAfterThePanelOpenedIsStillAsked() throws {
        let store = PINStore.inMemory()
        let (router, recorder) = makeRouter(pinStore: store)
        present(.update(Self.update), router, recorder)
        #expect(!router.updatePromptShowsPINLock)
        try store.save("1357")
        focus(.updateNow, router)
        #expect(router.handle(.select))
        #expect(router.screen == .pin(.installUpdate))
        #expect(recorder.installs == 0)
        enterPIN("1357", router)
        #expect(recorder.installs == 1)
    }

    @Test func pinRemovedWhileThePanelIsOpenInstallsWithoutAsking() throws {
        let store = PINStore.inMemory("1357")
        let (router, recorder) = makeRouter(pinStore: store)
        present(.update(Self.update), router, recorder)
        #expect(router.updatePromptShowsPINLock)
        try store.remove()
        focus(.updateNow, router)
        #expect(router.handle(.select))
        #expect(router.screen == .home)
        #expect(router.pinEntry == nil)
        #expect(recorder.installs == 1)
    }

    // MARK: Power, the power menu and the tile menu

    @Test func powerAndThePowerMenuWorkOverThePanel() {
        let (router, recorder) = makeRouter()
        present(.update(Self.update), router, recorder)
        #expect(router.handle(.power))
        #expect(recorder.powerPresses == 1)
        #expect(router.updatePrompt != nil)

        #expect(router.handle(.powerMenu))
        #expect(router.powerMenu != nil)
        // The power menu takes the commands; the panel waits under it.
        #expect(router.handle(.down))
        #expect(router.powerMenu?.focusedItem.action == .sleepMac)
        #expect(router.updatePrompt?.focusedItem.action == .whatsNew)
        #expect(router.handle(.select))
        #expect(recorder.powerActions == [.sleepMac])
        #expect(router.powerMenu == nil)
        #expect(router.updatePrompt?.kind == .update(Self.update))
        #expect(recorder.answers.isEmpty)

        // Home over both: the power menu closes, the panel answers Later, home.
        #expect(router.handle(.powerMenu))
        #expect(router.handle(.home))
        #expect(router.powerMenu == nil)
        #expect(router.updatePrompt == nil)
        #expect(recorder.answers == [.later])
    }

    @Test func theTileMenuCantOpenUnderThePanel() {
        let (router, recorder) = makeRouter()
        present(.update(Self.update), router, recorder)
        router.openTileMenu(0)
        #expect(router.tileMenu == nil)
        // Menu never reaches the home screen: it closes the panel like Back, and no tile menu opens.
        #expect(router.handle(.menu))
        #expect(router.tileMenu == nil)
        #expect(router.updatePrompt == nil)
        #expect(recorder.answers == [.later])
        // Arrows and Select don't reach the tiles while it's open.
        present(.update(Self.update), router, recorder)
        let focused = router.focus.index
        #expect(router.handle(.right))
        #expect(router.focus.index == focused)
        #expect(youtube.opens == 0)
    }

    // MARK: Settings and withdrawing (L11, L13)

    @Test func showWhatsNewPresentsOverSettingsAndOKReturnsToSettings() {
        let (router, recorder) = makeRouter()
        router.openSettings()
        router.settings.perform(.push(.homeScreen))
        router.showWhatsNew(Self.installedNotes)
        #expect(router.updatePrompt?.kind == .installed(Self.installedNotes))
        #expect(router.screen == .settings)
        #expect(router.isStillScreen)
        // Commands go to the panel, not to Settings.
        #expect(router.handle(.back))
        #expect(router.updatePrompt == nil)
        #expect(router.screen == .settings)
        #expect(router.settings.page == .homeScreen)
        #expect(recorder.answers == [.ok])

        router.showWhatsNew(Self.installedNotes)
        #expect(router.handle(.select))
        #expect(router.updatePrompt == nil)
        #expect(router.screen == .settings)
        #expect(router.settings.page == .homeScreen)
        #expect(recorder.answers == [.ok, .ok])
    }

    /// Security review L-b: only over Settings or the home screen, never over the PIN screen, Live TV, YouTube or a
    /// menu.
    @Test func showWhatsNewPresentsNothingElsewhere() {
        let (router, _) = makeRouter(pin: "1357")
        router.requestPIN(.openSettings)
        router.showWhatsNew(Self.installedNotes)
        #expect(router.updatePrompt == nil)
        _ = router.handle(.home)
        router.openLiveTV()
        router.showWhatsNew(Self.installedNotes)
        #expect(router.updatePrompt == nil)
        router.goHome()
        router.openYouTube()
        router.showWhatsNew(Self.installedNotes)
        #expect(router.updatePrompt == nil)
        router.goHome()
        router.openPowerMenu()
        router.showWhatsNew(Self.installedNotes)
        #expect(router.updatePrompt == nil)
        router.closePowerMenu()
        router.showWhatsNew(Self.installedNotes)
        #expect(router.updatePrompt?.kind == .installed(Self.installedNotes))
    }

    @Test func withdrawClosesTheUpdatePopupButNotTheNotes() {
        let (router, recorder) = makeRouter()
        present(.update(Self.update), router, recorder)
        recorder.due = nil
        router.updatePromptPending = false
        router.withdrawUpdatePrompt()
        #expect(router.updatePrompt == nil)
        #expect(recorder.answers.isEmpty)

        present(.update(Self.update), router, recorder)
        #expect(router.handle(.select))
        #expect(router.updatePrompt?.kind == .updateNotes(Self.update, Self.notes))
        router.withdrawUpdatePrompt()
        #expect(router.updatePrompt == nil)

        present(.afterUpdate(Self.installedNotes), router, recorder)
        router.withdrawUpdatePrompt()
        #expect(router.updatePrompt?.kind == .afterUpdate(Self.installedNotes))
    }

    @Test func noNotesMeansNoWhatsNewRowAndLaterFocused() {
        let (router, recorder) = makeRouter()
        present(.update(Self.updateWithoutNotes), router, recorder)
        #expect(router.updatePrompt?.items.map(\.action) == [.updateNow, .later])
        #expect(router.updatePrompt?.focusedItem.action == .later)
        #expect(router.handle(.select))
        #expect(recorder.answers == [.later])
        #expect(recorder.installs == 0)
    }
}
