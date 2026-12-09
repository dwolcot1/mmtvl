#if MMTVL_DEV || DEBUG
import Foundation
import Testing
@testable import MMTVL

/// A display that switches on paper only (a test never switches this Mac's display mode).
final class StubDisplayModes: PlexProbeDisplaySwitching {
    static let sixty = PlexProbeDisplayModes.Mode(width: 1920, height: 1080, pixelWidth: 3840, pixelHeight: 2160,
                                                  refreshRate: 60, modeID: 1)
    static let film = PlexProbeDisplayModes.Mode(width: 1920, height: 1080, pixelWidth: 3840, pixelHeight: 2160,
                                                 refreshRate: 23.976, modeID: 2)
    var current = sixty
    var original: PlexProbeDisplayModes.Mode?
    var switches: [PlexProbeDisplayModes.Mode] = []
    var restores = 0
    var refuses = false

    func choices() -> (modes: [PlexProbeDisplayModes.Mode], current: PlexProbeDisplayModes.Mode?) {
        (PlexProbeDisplayModes.choices(from: [Self.sixty, Self.film], current: current), current)
    }

    func switchTo(_ mode: PlexProbeDisplayModes.Mode) -> Bool {
        guard !refuses else { return false }
        if original == nil { original = current }
        switches.append(mode)
        current = mode
        return true
    }

    func restore() {
        restores += 1
        if let original { current = original }
        original = nil
    }

    var hasSwitched: Bool { original != nil }
}

/// M17 step 2.3: the probe's controls during playback, the seek test, the verdict and the record, with a fake server,
/// a stub player and a stub display (no mpv, no network, no display switch).
@MainActor
struct PlexProbeControlsTests {
    private typealias F = PlexProbeFixtures

    final class Saved {
        var records: [PlexProbeResults.Record] = []
    }

    private struct Setup {
        let model: PlexProbeModel
        let server: FakePlexServer
        let player: StubProbePlayer
        let display: StubDisplayModes
        let saved: Saved
    }

    private func makeSetup(seekTimeout: Duration = .seconds(15),
                           saveRecord: ((PlexProbeResults.Record) throws -> Void)? = nil) -> Setup {
        let player = StubProbePlayer()
        let display = StubDisplayModes()
        let saved = Saved()
        let server = F.fakeServer()
        server.on("GET \(F.host)/video/:/transcode/universal/decision", json: """
            {"MediaContainer":{"generalDecisionCode":1000,"generalDecisionText":"Direct play OK.",
              "directPlayDecisionCode":1000,"Metadata":[{"Media":[{"Part":[{"decision":"directplay"}]}]}]}}
            """)
        let model = PlexProbeModel(environment: PlexProbeModel.Environment(
            server: { (F.server, F.token) }, client: F.client, network: server.network, makePlayer: { player },
            displayModes: display,
            saveRecord: { record in
                saved.records.append(record)
                try saveRecord?(record)
            },
            seekTimeout: seekTimeout, statsInterval: .seconds(3600)))
        return Setup(model: model, server: server, player: player, display: display, saved: saved)
    }

    /// Opens, focuses the first HDR10 file, plays it to its first frame.
    private func playing(_ setup: Setup) async {
        setup.model.open()
        await setup.model.loadTask?.value
        let index = setup.model.classes.firstIndex { $0.mediaClass == .hdr10 }!
        for _ in 0..<index { _ = setup.model.handle(.down) }
        _ = setup.model.handle(.right)
        _ = setup.model.handle(.select)
        await setup.model.playTask?.value
        setup.player.onEvent?(.playing(milliseconds: 420))
    }

    private func focusMenu(_ item: PlexProbeModel.MenuItem, _ model: PlexProbeModel) {
        let target = model.menuItems.firstIndex(of: item)!
        while model.menuIndex > target { _ = model.handle(.up) }
        while model.menuIndex < target { _ = model.handle(.down) }
    }

    private func focusOption(_ id: String, _ model: PlexProbeModel) {
        focusMenu(.option(model.options.firstIndex { $0.id == id }!), model)
    }

    @Test func playbackKeys() async {
        let setup = makeSetup()
        await playing(setup)
        let model = setup.model
        _ = model.handle(.select)
        #expect(model.overlay == .stats)
        _ = model.handle(.select)
        #expect(model.overlay == .none)
        _ = model.handle(.left)
        _ = model.handle(.right)
        _ = model.handle(.rewind)
        _ = model.handle(.fastForward)
        #expect(setup.player.relativeSeeks == [-10, 10, -300, 300])
        #expect(model.record?.seekMilliseconds == [7, 7, 7, 7])
        _ = model.handle(.channelUp)
        _ = model.handle(.channelDown)
        #expect(setup.player.cycles.map(\.forward) == [true, false])
        #expect(setup.player.cycles.allSatisfy { $0.kind == .audio })
        #expect(model.message == "Audio Track: 2 · truehd")
        _ = model.handle(.playPause)
        #expect(model.isPaused)
        _ = model.handle(.playPause)
        #expect(!model.isPaused)
        _ = model.handle(.menu)
        #expect(model.overlay == .menu)
        _ = model.handle(.back)
        #expect(model.overlay == .none)
        #expect(model.playback == .playing)
    }

    @Test func theStatsPanelReadsMpv() async {
        let setup = makeSetup()
        await playing(setup)
        await setup.model.refreshStats()
        #expect(setup.model.snapshot == setup.player.snapshotToReturn)
        #expect(setup.model.record?.mpv["hwdec-current"] == "videotoolbox")
        #expect(setup.model.record?.render.draws == 300)
        let lines = PlexProbeView.statsLines(setup.model.snapshot, firstFrame: 420, decision: nil, paused: false)
        #expect(lines.contains("Decoder: videotoolbox · hevc"))
        #expect(lines.contains { $0.hasPrefix("Video in: 3840×2160") && $0.contains("pq") })
        #expect(lines.contains { $0.contains("first frame 420 ms") })
    }

    @Test func optionsApplyAndAreRecorded() async {
        let setup = makeSetup()
        await playing(setup)
        let model = setup.model
        _ = model.handle(.menu)
        focusOption("tone-mapping", model)
        _ = model.handle(.right)
        #expect(setup.player.applied.last.map { "\($0.name)=\($0.value)" } == "tone-mapping=clip")
        _ = model.handle(.left)
        #expect(setup.player.applied.last.map { "\($0.name)=\($0.value)" } == "tone-mapping=auto")
        focusOption("audio-mode", model)
        _ = model.handle(.select)
        _ = model.handle(.select)
        #expect(setup.player.applied.suffix(2).map { "\($0.name)=\($0.value)" }
                == ["audio-channels=7.1,5.1,stereo", "audio-spdif=ac3,dts"])
        #expect(model.record?.optionChanges.map { "\($0.name)=\($0.value)" }
                == ["tone-mapping=clip", "tone-mapping=auto", "audio-mode=pcm-auto-safe", "audio-mode=passthrough"])
    }

    /// L20: the renderer toggle recreates the render context; a curve only `gpu-next` has goes back to auto on `gpu`.
    @Test func aRendererChangeKeepsTheCurveListRight() async {
        let setup = makeSetup()
        await playing(setup)
        let model = setup.model
        _ = model.handle(.menu)
        focusOption("tone-mapping", model)
        let spline = PlexProbeOptionsMenu.gpuNextCurves.firstIndex(of: "spline")!
        for _ in 0..<spline { _ = model.handle(.right) }
        #expect(model.options.first { $0.id == "tone-mapping" }?.value == "spline")
        focusOption("renderer", model)
        _ = model.handle(.right)   // gpu-next
        #expect(setup.player.renderers == ["gpu-next"])
        #expect(model.options.first { $0.id == "tone-mapping" }?.value == "spline")
        _ = model.handle(.right)   // gpu
        #expect(setup.player.renderers == ["gpu-next", "gpu"])
        #expect(model.options.first { $0.id == "tone-mapping" }?.value == "auto")
        #expect(model.options.first { $0.id == "tone-mapping" }?.values == PlexProbeOptionsMenu.gpuCurves)
        #expect(setup.player.applied.last.map { "\($0.name)=\($0.value)" } == "tone-mapping=auto")
        _ = model.handle(.right)   // default
        #expect(setup.player.renderers.last == .some(nil))
    }

    @Test func theSeekTestTimesTwentySeeks() async {
        let setup = makeSetup()
        await playing(setup)
        let model = setup.model
        _ = model.handle(.menu)
        focusMenu(.seekTest, model)
        _ = model.handle(.select)
        await model.seekTestTask?.value
        #expect(setup.player.fractionSeeks == PlexProbeModel.seekTestFractions)
        let samples = model.record?.seekTest ?? []
        #expect(samples.count == 20)
        #expect(samples.map(\.fraction) == PlexProbeModel.seekTestFractions)
        #expect(samples.allSatisfy { $0.milliseconds != nil })
        guard case .finished(let summary) = model.seekTest else {
            Issue.record("expected finished, got \(String(describing: model.seekTest))")
            return
        }
        #expect(summary.hasPrefix("Seek test: 20 seeks · median"))
        #expect(summary.hasSuffix("0 timed out"))
        // Manual seeks aren't mixed into the test.
        #expect(model.record?.seekMilliseconds == [])
    }

    @Test func aSeekThatNeverRestartsTimesOut() async {
        let setup = makeSetup(seekTimeout: .milliseconds(5))
        setup.player.seekAnswer = nil
        await playing(setup)
        _ = setup.model.handle(.menu)
        focusMenu(.seekTest, setup.model)
        _ = setup.model.handle(.select)
        await setup.model.seekTestTask?.value
        #expect(setup.model.record?.seekTest?.count == 20)
        #expect(setup.model.record?.seekTest?.allSatisfy { $0.milliseconds == nil } == true)
        #expect(PlexProbeModel.seekSummary(setup.model.record?.seekTest ?? []) == "Seek test: 20 seeks · 20 timed out")
        // QA Q3: each timed-out seek is forgotten by the player, so its late restart isn't reported as a seek.
        #expect(setup.player.forgottenSeeks == 20)
    }

    /// QA Q3: the player's seek clock. A restart after a forgotten (timed-out) seek reports nothing; the next seek is
    /// timed from its own command, not the forgotten one's.
    @Test func aTimedOutSeekIsNotTheNextSeeksTime() {
        let t0 = ContinuousClock.now
        var clock = PlexProbeSeekClock()
        clock.start(at: t0)
        clock.forget()
        #expect(clock.restarted(at: t0 + .milliseconds(15_000)) == nil, "an unrelated restart isn't a seek")
        clock.start(at: t0 + .milliseconds(20_000))
        #expect(clock.restarted(at: t0 + .milliseconds(20_250)) == 250)
        #expect(clock.restarted(at: t0 + .milliseconds(21_000)) == nil, "one restart per seek")
        // Without the forget (the old behaviour), the first restart would have been reported as a 15 s seek.
        var unforgotten = PlexProbeSeekClock()
        unforgotten.start(at: t0)
        #expect(unforgotten.restarted(at: t0 + .milliseconds(15_000)) == 15_000)
    }

    @Test func backStopsTheSeekTest() async {
        let setup = makeSetup()
        setup.player.seekAnswer = nil
        await playing(setup)
        _ = setup.model.handle(.menu)
        focusMenu(.seekTest, setup.model)
        _ = setup.model.handle(.select)
        await Task.yield()
        #expect(setup.model.seekTest == .running(done: 0, total: 20))
        // While it runs, only Back or Menu do anything.
        _ = setup.model.handle(.down)
        _ = setup.model.handle(.back)
        #expect(setup.model.seekTestTask == nil)
        #expect(setup.model.overlay == .menu)
        #expect(setup.model.playback == .playing)
        guard case .finished(let text) = setup.model.seekTest else {
            Issue.record("expected finished")
            return
        }
        #expect(text.hasPrefix("Seek test stopped after 0 seeks."))
    }

    @Test func theSpeakerWalkSaysItIsSkipped() async {
        let setup = makeSetup()
        await playing(setup)
        _ = setup.model.handle(.menu)
        focusMenu(.speakerWalk, setup.model)
        _ = setup.model.handle(.select)
        #expect(!PlexProbeSpeakerWalk.isAvailable)
        #expect(setup.model.message == PlexProbeSpeakerWalk.unavailableText)
        // Step 4.4: the row is always in the menu, and says why before it is chosen.
        #expect(PlexProbeSpeakerWalk.rowDetail == "Not in this build: mpv has no lavfi input")
        // It is reachable: the menu's window keeps the focused row on screen.
        let window = PlexProbeRowWindow.make(count: setup.model.menuItems.count, focused: setup.model.menuIndex,
                                             capacity: PlexProbeLayout.menuCapacity)
        #expect(window.range.contains(setup.model.menuIndex))
    }

    @Test func theDisplayModeSwitchesOnSelectAndIsPutBackOnClose() async {
        let setup = makeSetup()
        await playing(setup)
        let model = setup.model
        _ = model.handle(.menu)
        #expect(model.displayChoices == [StubDisplayModes.sixty, StubDisplayModes.film])
        focusMenu(.displayMode, model)
        _ = model.handle(.right)
        // Left/Right only pick; Select switches.
        #expect(setup.display.switches.isEmpty)
        _ = model.handle(.select)
        #expect(setup.display.switches == [StubDisplayModes.film])
        #expect(model.displayCurrent == StubDisplayModes.film)
        #expect(model.record?.optionChanges.last.map { "\($0.name)=\($0.value)" } == "display=3840 × 2160 23.976 Hz")
        model.close()
        #expect(setup.display.restores == 1)
        #expect(setup.display.current == StubDisplayModes.sixty)
        // The record was saved with the mode in force.
        #expect(setup.saved.records.count == 1)
        #expect(setup.saved.records.first?.options["display"] == "3840 × 2160 23.976 Hz")
        #expect(setup.saved.records.first?.ended == "home")
    }

    @Test func aRefusedDisplaySwitchSaysSo() async {
        let setup = makeSetup()
        setup.display.refuses = true
        await playing(setup)
        _ = setup.model.handle(.menu)
        focusMenu(.displayMode, setup.model)
        _ = setup.model.handle(.right)
        _ = setup.model.handle(.select)
        #expect(setup.model.displayCurrent == StubDisplayModes.sixty)
        #expect(setup.model.message == "macOS didn't switch the display mode.")
    }

    /// The step's "done when", with stubs: one playback, two option changes, a seek test and a verdict leave one
    /// complete record, written once to a real (temporary) `results.jsonl`.
    @Test func onePlaybackLeavesOneCompleteLine() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "PlexProbeControlsTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = PlexProbeResults.Store(url: folder.appending(path: "results.jsonl"))
        let setup = makeSetup(saveRecord: { try store.append($0) })
        await playing(setup)
        let model = setup.model
        await model.refreshStats()
        _ = model.handle(.menu)
        focusOption("deband", model)
        _ = model.handle(.select)
        focusOption("target-peak", model)
        _ = model.handle(.right)
        focusMenu(.seekTest, model)
        _ = model.handle(.select)
        await model.seekTestTask?.value
        _ = model.handle(.back)   // closes the menu
        _ = model.handle(.back)   // ends the playback: the verdict sheet
        #expect(model.overlay == .verdict)
        #expect(setup.saved.records.isEmpty, "nothing saved before the verdict")
        // Problem: Too Dark and Stutter.
        func select(_ item: PlexProbeModel.VerdictItem) {
            let target = model.verdictItems.firstIndex(of: item)!
            while model.verdictIndex < target { _ = model.handle(.down) }
            while model.verdictIndex > target { _ = model.handle(.up) }
            _ = model.handle(.select)
        }
        select(.tag(.stutter))
        select(.tag(.tooDark))
        select(.saveProblem)
        #expect(model.overlay == .none)
        #expect(model.notice == "Result saved to results.jsonl.")
        // Home afterwards doesn't save it again.
        model.close()
        let records = store.read()
        #expect(records.count == 1)
        let data = try Data(contentsOf: store.url)
        #expect(data.filter { $0 == 0x0A }.count == 1)
        let record = try #require(records.first)
        #expect(record.ratingKey == F.expected[.hdr10])
        #expect(record.classes.contains("hdr10"))
        #expect(record.mode == "direct")
        #expect(record.decision?.generalCode == 1000)
        #expect(record.firstFrameMilliseconds == 420)
        #expect(record.optionChanges.map { "\($0.name)=\($0.value)" } == ["deband=yes", "target-peak=100"])
        #expect(record.options["deband"] == "yes")
        #expect(record.options["target-peak"] == "100")
        #expect(record.seekTest?.count == 20)
        #expect(record.mpv["video-params/gamma"] == "pq")
        #expect(record.render.draws == 300)
        #expect(record.ended == "back")
        #expect(record.verdict == .problem([.tooDark, .stutter]))
        // No secrets or paths in the line.
        let text = String(decoding: data, as: UTF8.self)
        #expect(!text.contains(F.token))
        #expect(!text.contains(F.host))
        #expect(!text.contains("/library/parts"))
    }

    @Test func theEndAsksForAVerdictAndBackSkipsIt() async {
        let setup = makeSetup()
        await playing(setup)
        setup.player.onEvent?(.ended)
        #expect(setup.model.overlay == .verdict)
        #expect(setup.saved.records.isEmpty)
        _ = setup.model.handle(.select)   // Good
        #expect(setup.saved.records.map(\.verdict) == [.good])
        #expect(setup.saved.records.first?.ended == "eof")
        // Again, skipped.
        _ = setup.model.handle(.select)
        await setup.model.playTask?.value
        setup.player.onEvent?(.playing(milliseconds: 1))
        _ = setup.model.handle(.back)
        _ = setup.model.handle(.back)
        #expect(setup.saved.records.count == 2)
        // Step 4.1a: recorded as skipped, not as never asked.
        #expect(setup.saved.records.last?.verdict == .skipped)
        #expect(setup.saved.records.last?.ended == "back")
    }

    /// Every playback leaves exactly one record: a failure, Home during playback, Power-off.
    @Test func everyExitSavesOnce() async {
        let setup = makeSetup()
        await playing(setup)
        setup.player.onEvent?(.failed("[ffmpeg] tls: Peer certificate failed verification"))
        _ = setup.model.handle(.back)
        #expect(setup.saved.records.count == 1)
        #expect(setup.saved.records.last?.ended == "failed")
        #expect(setup.saved.records.last?.error == "[ffmpeg] tls: Peer certificate failed verification")
        #expect(setup.model.overlay == .none, "no verdict for a failure")
        _ = setup.model.handle(.select)
        await setup.model.playTask?.value
        setup.player.onEvent?(.playing(milliseconds: 1))
        setup.model.stopPlayback()
        #expect(setup.saved.records.count == 2)
        #expect(setup.saved.records.last?.ended == "stopped")
        _ = setup.model.handle(.select)
        await setup.model.playTask?.value
        setup.model.close()
        setup.model.close()
        #expect(setup.saved.records.count == 3)
        #expect(setup.saved.records.last?.ended == "home")
        #expect(setup.saved.records.last?.firstFrameMilliseconds == nil)
    }

    @Test func aFailedSaveSaysSo() async {
        struct Refused: Error {}
        let setup = makeSetup(saveRecord: { _ in throw Refused() })
        await playing(setup)
        setup.model.stopPlayback()
        #expect(setup.model.notice == "Couldn't save the result (see the log).")
    }
}

/// M17 step 2.3: L20's option list, pure.
struct PlexProbeOptionsMenuTests {
    @Test func theFirstValuesAreTheCoresStart() {
        let options = PlexProbeOptionsMenu.initial()
        #expect(options.map(\.id) == ["renderer", "tone-mapping", "hdr-compute-peak", "target-peak", "hwdec", "deband",
                                      "interpolation", "audio-mode"])
        #expect(options.allSatisfy { $0.index == 0 })
        let base = Dictionary(PlexProbeOptions.base().map { ($0.name, $0.value) }, uniquingKeysWith: { a, _ in a })
        #expect(options.first { $0.id == "hwdec" }?.value == base["hwdec"])
        #expect(PlexProbeOptionsMenu.assignments(id: "audio-mode", value: "pcm-7.1").contains { $0.name == "audio-channels" && $0.value == base["audio-channels"] })
        #expect(PlexProbeOptionsMenu.assignments(id: "renderer", value: "gpu").isEmpty)
        #expect(PlexProbeOptionsMenu.assignments(id: "audio-mode", value: "pcm-auto-safe").map { "\($0.name)=\($0.value)" }
                == ["audio-spdif=", "audio-channels=auto-safe"])
    }

    @Test func startSecondsAreAPerFileOption() throws {
        let options = try #require(PlexProbeOptions.loadOptions(token: PlexProbeFixtures.token, startSeconds: 754.25))
        #expect(options.hasSuffix(",start=754.250"))
        #expect(PlexProbeOptions.startOptions(percent: nil, seconds: .nan).isEmpty)
        #expect(PlexProbeOptions.startOptions(percent: 40, seconds: 12) == ["start=40%"])
    }
}
#endif
