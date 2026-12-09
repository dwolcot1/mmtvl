#if MMTVL_DEV || DEBUG
import Foundation
import Testing
@testable import MMTVL

/// Records what the probe model asks of its player.
final class StubProbePlayer: PlexProbePlaying {
    var onEvent: ((PlexProbePlayerEvent) -> Void)?
    var videoView: MPVVideoView? { nil }
    var plays: [(url: URL, token: String, startPercent: Int?)] = []
    var stops = 0
    var accepts = true

    func play(url: URL, token: String, startPercent: Int?) -> Bool {
        plays.append((url, token, startPercent))
        return accepts
    }

    func stop() { stops += 1 }

    var streams: [(url: URL, token: String, session: String)] = []
    func playStream(url: URL, token: String, session: String) -> Bool {
        streams.append((url, token, session))
        return accepts
    }

    var forgets = 0
    func forgetSecrets() { forgets += 1 }

    // Step 2.3.
    var paused = false
    var relativeSeeks: [Double] = []
    var fractionSeeks: [Double] = []
    /// When set, each seek answers at once with `.seeked(milliseconds:)`; nil: no answer (a seek that never restarts).
    var seekAnswer: Int? = 7
    var applied: [(name: String, value: String)] = []
    var renderers: [String?] = []
    var cycles: [(kind: PlexProbeTrackKind, forward: Bool)] = []
    var trackAnswer = "2 · truehd"
    var snapshotToReturn = PlexProbeSnapshot(
        properties: ["hwdec-current": "videotoolbox", "video-format": "hevc", "video-params/w": "3840",
                     "video-params/h": "2160", "video-params/gamma": "pq", "current-ao": "coreaudio",
                     "audio-out-params/channel-count": "8", "frame-drop-count": "0", "time-pos": "12.5"],
        render: PlexProbeResults.RenderTotals(draws: 300, updates: 301, slowDraws: 1, longestRenderMilliseconds: 4.5,
                                              longestUpdateToDrawMilliseconds: 9, longestDrawGapMilliseconds: 33),
        renderer: "default")

    func togglePause() -> Bool {
        paused.toggle()
        return paused
    }

    func seek(by seconds: Double) {
        relativeSeeks.append(seconds)
        if let seekAnswer { onEvent?(.seeked(milliseconds: seekAnswer)) }
    }

    var forgottenSeeks = 0
    func forgetSeek() { forgottenSeeks += 1 }

    func seek(toFraction fraction: Double) {
        fractionSeeks.append(fraction)
        if let seekAnswer { onEvent?(.seeked(milliseconds: seekAnswer + fractionSeeks.count)) }
    }

    func apply(_ assignments: [(name: String, value: String)]) { applied += assignments }
    func setRenderer(_ renderer: String?) { renderers.append(renderer) }

    func cycleTrack(_ kind: PlexProbeTrackKind, forward: Bool) -> String {
        cycles.append((kind, forward))
        return trackAnswer
    }

    func snapshot() async -> PlexProbeSnapshot { snapshotToReturn }

    /// Step 4.1a: what mpv said drew.
    var drawnRenderer: String? = "gpu-next"

    /// Step 4.1c: what the player measured.
    var measures = PlexProbeMeasures.Playback()
}

/// M17 step 2.2: the probe screen's states and keys, with a fake server and a stub player (no mpv, no network).
struct PlexProbeModelTests {
    private typealias F = PlexProbeFixtures

    private struct Setup {
        let model: PlexProbeModel
        let server: FakePlexServer
        let player: StubProbePlayer
    }

    private func makeModel(server: FakePlexServer = F.fakeServer(), connected: Bool = true) -> Setup {
        let player = StubProbePlayer()
        server.on("GET \(F.host)/video/:/transcode/universal/decision", json: """
            {"MediaContainer":{"generalDecisionCode":1000,"generalDecisionText":"Direct play OK.",
              "directPlayDecisionCode":1000,"Metadata":[{"Media":[{"Part":[{"decision":"directplay"}]}]}]}}
            """)
        let model = PlexProbeModel(environment: PlexProbeModel.Environment(
            server: { connected ? (F.server, F.token) : nil },
            client: F.client,
            network: server.network,
            makePlayer: { player }))
        return Setup(model: model, server: server, player: player)
    }

    private func openReady(_ setup: Setup) async {
        setup.model.open()
        await setup.model.loadTask?.value
    }

    /// Focus the class, then its first file.
    private func focusFile(of mediaClass: PlexProbeCatalog.MediaClass, _ model: PlexProbeModel) {
        let index = model.classes.firstIndex { $0.mediaClass == mediaClass }!
        for _ in 0..<index { _ = model.handle(.down) }
        _ = model.handle(.right)
    }

    @Test func openingScansAndListsEveryClass() async {
        let setup = makeModel()
        await openReady(setup)
        #expect(setup.model.phase == .ready)
        #expect(setup.model.classes.map(\.mediaClass) == PlexProbeCatalog.MediaClass.allCases)
        #expect(setup.model.column == .classes)
        #expect(setup.model.files.first?.ratingKey == F.expected[.sdrFilm])
        // A second open reuses the report: no new requests.
        let count = setup.server.requests.count
        setup.model.close()
        setup.model.open()
        await setup.model.loadTask?.value
        #expect(setup.model.phase == .ready)
        #expect(setup.server.requests.count == count)
    }

    @Test func noServerFailsAndSelectTriesAgain() async {
        let setup = makeModel(connected: false)
        await openReady(setup)
        guard case .failed = setup.model.phase else {
            Issue.record("expected failed, got \(setup.model.phase)")
            return
        }
        #expect(setup.model.handle(.select) == .handled)
        #expect(setup.model.phase == .connecting)
        await setup.model.loadTask?.value
        #expect(setup.model.handle(.back) == .leave)
    }

    @Test func listKeys() async {
        let setup = makeModel()
        await openReady(setup)
        let model = setup.model
        #expect(model.handle(.up) == .handled)
        #expect(model.classIndex == 0)
        _ = model.handle(.down)
        #expect(model.classIndex == 1)
        _ = model.handle(.select)
        #expect(model.column == .files)
        _ = model.handle(.left)
        #expect(model.column == .classes)
        // Down past the end stays on the last class.
        for _ in 0..<40 { _ = model.handle(.down) }
        #expect(model.classIndex == model.classes.count - 1)
        #expect(model.handle(.back) == .leave)
        #expect(setup.player.plays.isEmpty)
    }

    @Test func selectAsksForADecisionThenPlaysTheBarePartURL() async throws {
        let setup = makeModel()
        await openReady(setup)
        focusFile(of: .hdr10, setup.model)
        #expect(setup.model.handle(.select) == .handled)
        #expect(setup.model.playback == .starting)
        await setup.model.playTask?.value
        let decision = try #require(setup.server.requests.last { $0.url?.path().hasSuffix("/decision") == true })
        #expect(decision.value(forHTTPHeaderField: "X-Plex-Token") == F.token)
        #expect(!(decision.url?.absoluteString.contains(F.token) ?? true))
        let play = try #require(setup.player.plays.first)
        #expect(play.url.absoluteString == "https://pms.example:32400/library/parts/10200/1700000000/file.mkv")
        #expect(play.token == F.token)
        #expect(play.startPercent == nil)
        #expect(setup.model.decisionText == "Direct play OK.")
        #expect(setup.model.isShowingVideo)
        setup.player.onEvent?(.playing(milliseconds: 420))
        #expect(setup.model.playback == .playing)
        // Back: playback stopped, the verdict sheet (step 2.3); Back skips it (to the list); Back again leaves.
        #expect(setup.model.handle(.back) == .handled)
        #expect(setup.model.playback == .none)
        #expect(setup.model.overlay == .verdict)
        #expect(setup.player.stops == 1)
        #expect(!setup.model.isShowingVideo)
        #expect(setup.model.handle(.back) == .handled)
        #expect(setup.model.overlay == .none)
        #expect(setup.model.handle(.back) == .leave)
    }

    @Test func playPauseStartsAt40Percent() async throws {
        let setup = makeModel()
        await openReady(setup)
        focusFile(of: .sdrFilm, setup.model)
        _ = setup.model.handle(.playPause)
        await setup.model.playTask?.value
        #expect(setup.player.plays.first?.startPercent == 40)
        // Play/Pause on the classes column does nothing.
        _ = setup.model.handle(.back)
        _ = setup.model.handle(.left)
        _ = setup.model.handle(.playPause)
        #expect(setup.player.plays.count == 1)
    }

    @Test func aRefusedDecisionFailsWithoutLoading() async {
        let setup = makeModel()
        await openReady(setup)
        setup.server.on("GET \(F.host)/video/:/transcode/universal/decision", status: 401, json: "{}")
        focusFile(of: .sdrFilm, setup.model)
        _ = setup.model.handle(.select)
        await setup.model.playTask?.value
        guard case .failed = setup.model.playback else {
            Issue.record("expected failed, got \(setup.model.playback)")
            return
        }
        #expect(setup.player.plays.isEmpty)
        _ = setup.model.handle(.back)
        #expect(setup.model.playback == .none)
    }

    @Test func playerFailuresAndTheEndShowOnScreen() async {
        let setup = makeModel()
        await openReady(setup)
        focusFile(of: .sdrFilm, setup.model)
        _ = setup.model.handle(.select)
        await setup.model.playTask?.value
        setup.player.onEvent?(.failed("[ffmpeg] tls: Peer certificate failed verification"))
        #expect(setup.model.playback == .failed("[ffmpeg] tls: Peer certificate failed verification"))
        #expect(!setup.model.isShowingVideo)
        _ = setup.model.handle(.back)
        _ = setup.model.handle(.select)
        await setup.model.playTask?.value
        setup.player.onEvent?(.playing(milliseconds: 5))
        setup.player.onEvent?(.ended)
        #expect(setup.model.playback == .none)
        #expect(setup.model.notice == "Playback ended.")
        // Step 2.3: the verdict sheet follows the end.
        #expect(setup.model.overlay == .verdict)
    }

    @Test func aLoadMpvRefusesFails() async {
        let setup = makeModel()
        setup.player.accepts = false
        await openReady(setup)
        focusFile(of: .sdrFilm, setup.model)
        _ = setup.model.handle(.select)
        await setup.model.playTask?.value
        guard case .failed = setup.model.playback else {
            Issue.record("expected failed, got \(setup.model.playback)")
            return
        }
    }

    @Test func closeStopsPlaybackAndLateEventsAreDropped() async {
        let setup = makeModel()
        await openReady(setup)
        focusFile(of: .sdrFilm, setup.model)
        _ = setup.model.handle(.select)
        await setup.model.playTask?.value
        setup.model.close()
        #expect(setup.player.stops == 1)
        #expect(setup.model.playback == .none)
        #expect(setup.model.phase == .idle)
        setup.player.onEvent?(.playing(milliseconds: 10))
        #expect(setup.model.playback == .none)
    }

    /// QA minor: closing drops the token (model and player); reopening connects again but keeps the catalog.
    @Test func closeDropsTheToken() async {
        var connects = 0
        let setup = makeModel()
        let counting = PlexProbeModel(environment: PlexProbeModel.Environment(
            server: { connects += 1; return (F.server, F.token) }, client: F.client, network: setup.server.network,
            makePlayer: { setup.player }))
        counting.open()
        await counting.loadTask?.value
        focusFile(of: .sdrFilm, counting)
        _ = counting.handle(.select)
        await counting.playTask?.value
        #expect(counting.holdsToken)
        counting.close()
        #expect(!counting.holdsToken)
        #expect(setup.player.stops == 1)
        #expect(setup.player.forgets == 1)
        let requests = setup.server.requests.count
        counting.open()
        await counting.loadTask?.value
        #expect(connects == 2)
        #expect(counting.phase == .ready)
        #expect(counting.report != nil)
        #expect(setup.server.requests.count == requests, "no new scan")
    }
}

/// M17 step 2.2: the router's side of the probe (findings E's switches).
struct AppRouterPlexProbeTests {
    private func makeRouter(liveTV: FakeLiveTV = FakeLiveTV()) -> (AppRouter, PlexProbeModel, StubProbePlayer) {
        let items = LaunchItem.defaults
        let (settings, _) = makeSettingsModel(items: items)
        let router = AppRouter(items: items, launcher: AppLauncher(), settings: settings, youtube: FakeYouTube(),
                               liveTV: liveTV, pinStore: .inMemory(), tileArt: makeTestTileArt())
        let player = StubProbePlayer()
        let server = PlexProbeFixtures.fakeServer()
        let probe = PlexProbeModel(environment: PlexProbeModel.Environment(
            server: { (PlexProbeFixtures.server, PlexProbeFixtures.token) }, client: PlexProbeFixtures.client,
            network: server.network, makePlayer: { player }))
        router.plexProbe = probe
        return (router, probe, player)
    }

    @Test func openingStopsThePreviewAndHomeCloses() async {
        let liveTV = FakeLiveTV()
        liveTV.previewChannelID = "ch1"
        let (router, probe, _) = makeRouter(liveTV: liveTV)
        router.openPlexProbe()
        #expect(router.screen == .plexProbe)
        #expect(liveTV.previewChannelID == nil)
        #expect(probe.isOpen)
        await probe.loadTask?.value
        #expect(router.handle(.home))
        #expect(router.screen == .home)
        #expect(!probe.isOpen)
    }

    @Test func backFromTheListGoesHome() async {
        let (router, probe, _) = makeRouter()
        router.openPlexProbe()
        await probe.loadTask?.value
        _ = router.handle(.back)
        #expect(router.screen == .home)
    }

    @Test func fromLiveTVTheChannelStops() {
        let liveTV = FakeLiveTV()
        let (router, _, _) = makeRouter(liveTV: liveTV)
        router.openLiveTV()
        router.openPlexProbe()
        #expect(router.screen == .plexProbe)
        #expect(liveTV.leavesKeepingPreview == [false])
    }

    @Test func stillOnlyWithoutVideo() async {
        let (router, probe, player) = makeRouter()
        router.openPlexProbe()
        await probe.loadTask?.value
        #expect(router.isStillScreen)
        _ = router.handle(.right)
        _ = router.handle(.select)
        await probe.playTask?.value
        player.onEvent?(.playing(milliseconds: 1))
        #expect(!router.isStillScreen)
    }

    /// QA minor: Power-off stops the probe's playback at once, like Live TV.
    @Test func powerOffStopsTheProbe() async {
        let (router, probe, player) = makeRouter()
        router.openPlexProbe()
        await probe.loadTask?.value
        _ = router.handle(.right)
        _ = router.handle(.select)
        await probe.playTask?.value
        player.onEvent?(.playing(milliseconds: 1))
        router.stopPlaybackForPowerOff()
        #expect(player.stops == 1)
        #expect(probe.playback == .none)
    }

    @Test func noProbeNoScreen() {
        let items = LaunchItem.defaults
        let (settings, _) = makeSettingsModel(items: items)
        let router = AppRouter(items: items, launcher: AppLauncher(), settings: settings, youtube: FakeYouTube(),
                               liveTV: FakeLiveTV(), pinStore: .inMemory(), tileArt: makeTestTileArt())
        router.openPlexProbe()
        #expect(router.screen == .home)
    }

    @Test func theSettingsRowOpensTheProbe() {
        let (settings, _) = makeSettingsModel(items: LaunchItem.defaults)
        settings.perform(.push(.system))
        let row = settings.sections.flatMap(\.rows).first { $0.id == "plexProbe" }
        #expect(row?.action == .openPlexProbe)
    }
}
#endif
