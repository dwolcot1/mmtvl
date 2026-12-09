#if MMTVL_DEV || DEBUG
import Foundation
import Testing
@testable import MMTVL

/// M17 step 4.1c: the probe's measurements (stalls, seek waits, the cache lead, the server's transcode session, the
/// playlist's shape). Pure parts with their own instants; the model's polling with a fake server (`.example` hosts).
struct PlexProbeMeasuresTests {
    private typealias M = PlexProbeMeasures
    private static let zero = ContinuousClock.now
    private static func at(_ seconds: Double) -> ContinuousClock.Instant { zero + .milliseconds(Int(seconds * 1000)) }

    // MARK: Stalls and seek waits

    @Test func stallsCountOnlyAfterTheFirstFrameAndOutsideSeeks() {
        var meter = PlexProbePlaybackMeter()
        // The initial load: waiting for the cache isn't a stall.
        meter.sample(at: Self.at(0.2), pausedForCache: true, seeking: false, cacheSeconds: 0, position: nil)
        meter.sample(at: Self.at(1.0), pausedForCache: true, seeking: false, cacheSeconds: 0, position: nil)
        meter.firstFrame(at: Self.at(1.2))
        meter.sample(at: Self.at(1.4), pausedForCache: false, seeking: false, cacheSeconds: 2, position: 0.2)
        #expect(meter.playback.stalls == M.Stalls())
        // A 2 s stall.
        meter.sample(at: Self.at(3.0), pausedForCache: true, seeking: false, cacheSeconds: 0, position: 1.8)
        meter.sample(at: Self.at(4.0), pausedForCache: true, seeking: false, cacheSeconds: 0, position: 1.8)
        meter.sample(at: Self.at(5.0), pausedForCache: false, seeking: false, cacheSeconds: 1, position: 1.9)
        #expect(meter.playback.stalls == M.Stalls(count: 1, totalMilliseconds: 2000, longestMilliseconds: 2000))
        // A seek: its wait isn't a stall, and mpv's `seeking` alone excludes too.
        meter.seekStarted(at: Self.at(6.0))
        meter.sample(at: Self.at(7.0), pausedForCache: true, seeking: true, cacheSeconds: 0, position: nil)
        meter.sample(at: Self.at(20.0), pausedForCache: true, seeking: false, cacheSeconds: 0, position: nil)
        meter.restarted(at: Self.at(22.6))
        #expect(meter.playback.stalls.count == 1)
        #expect(meter.playback.seekWaits == M.SeekWaits(count: 1, longestMilliseconds: 16_600, unfinished: 0))
        meter.sample(at: Self.at(23.0), pausedForCache: false, seeking: true, cacheSeconds: 0, position: 12)
        #expect(meter.playback.stalls.count == 1)
        // A stall open when a seek starts ends there.
        meter.sample(at: Self.at(24.0), pausedForCache: true, seeking: false, cacheSeconds: 0, position: 12)
        meter.seekStarted(at: Self.at(25.0))
        #expect(meter.playback.stalls == M.Stalls(count: 2, totalMilliseconds: 3000, longestMilliseconds: 2000))
        // A second command before the restart: the wait runs from the first.
        meter.seekStarted(at: Self.at(25.5))
        meter.restarted(at: Self.at(26.0))
        #expect(meter.playback.seekWaits == M.SeekWaits(count: 2, longestMilliseconds: 16_600, unfinished: 0))
        #expect(meter.playback.lastPosition == 12)
    }

    @Test func aReloadWaitsForItsFirstFrameAndTheEndClosesWhatIsOpen() {
        var meter = PlexProbePlaybackMeter()
        meter.firstFrame(at: Self.at(0))
        meter.seekStarted(at: Self.at(1))
        meter.reloadStarted(at: Self.at(2))
        #expect(meter.playback.seekWaits.unfinished == 1)
        meter.sample(at: Self.at(3), pausedForCache: true, seeking: false, cacheSeconds: 0, position: nil)
        meter.sample(at: Self.at(4), pausedForCache: true, seeking: false, cacheSeconds: 0, position: nil)
        #expect(meter.playback.stalls.count == 0)
        meter.firstFrame(at: Self.at(5))
        meter.sample(at: Self.at(6), pausedForCache: true, seeking: false, cacheSeconds: 0, position: 3)
        // Ended while stalled, with a seek waiting.
        meter.seekStarted(at: Self.at(8))
        meter.sample(at: Self.at(9), pausedForCache: true, seeking: false, cacheSeconds: 0, position: 3)
        let ended = meter.finished(at: Self.at(10))
        #expect(ended.stalls == M.Stalls(count: 1, totalMilliseconds: 2000, longestMilliseconds: 2000))
        #expect(ended.seekWaits.unfinished == 2)
        // `finished` doesn't change the meter.
        #expect(meter.playback.seekWaits.unfinished == 1)
    }

    @Test func theCacheLeadIsSampledEveryFiveSecondsOutsideSeeks() {
        var meter = PlexProbePlaybackMeter()
        meter.sample(at: Self.at(0), pausedForCache: false, seeking: false, cacheSeconds: 9, position: nil)
        meter.firstFrame(at: Self.at(0.5))
        let values: [Double] = [4.2, 3.0, 2.0, 1.0, 0.5, 6.0, 7.0, 8.0, 9.0, 10.0, 3.5]
        for (index, value) in values.enumerated() {
            meter.sample(at: Self.at(1 + Double(index)), pausedForCache: false, seeking: false, cacheSeconds: value,
                         position: Double(index))
        }
        // Taken at 1 s, 6 s and 11 s.
        #expect(meter.playback.cache == M.CacheLead(samples: 3, minSeconds: 3.5, lastSeconds: 3.5))
        // Inside a seek, not taken (the cache is empty while mpv seeks).
        meter.seekStarted(at: Self.at(12))
        meter.sample(at: Self.at(17), pausedForCache: false, seeking: false, cacheSeconds: 0, position: nil)
        #expect(meter.playback.cache.samples == 3)
        meter.restarted(at: Self.at(18))
        meter.sample(at: Self.at(18.2), pausedForCache: false, seeking: false, cacheSeconds: 5, position: nil)
        #expect(meter.playback.cache == M.CacheLead(samples: 4, minSeconds: 3.5, lastSeconds: 5))
    }

    // MARK: Draw gaps

    final class Recorder { var recorder = PlaybackStats.RenderRecorder() }

    @Test func aSeeksWaitIsntTheLongestGap() {
        let box = Recorder()
        let ms: UInt64 = 1_000_000
        func draw(_ at: UInt64) { box.recorder.draw(at: at * ms, renderNanos: ms) }
        let take: (Bool) -> PlaybackStats.RenderTimings = { box.recorder.take(restart: $0) }
        var ledger = PlexProbeRenderLedger()
        draw(0); draw(16); draw(40)
        ledger.add(box.recorder.take(restart: false))
        // A seek: one redraw in the window, then the first new frame drawn before the restart is handled.
        ledger.openWindow(taking: take)
        draw(100)
        draw(16_700)
        ledger.closeWindow(taking: take)
        draw(16_717); draw(16_750)
        ledger.add(box.recorder.take(restart: false))
        #expect(ledger.totals.draws == 7)
        #expect(ledger.totals.longestDrawGapMilliseconds == 33)
        // Without the window the wait would have been the longest gap.
        var plain = PlaybackStats.RenderRecorder()
        for at: UInt64 in [0, 16, 40, 100, 16_700, 16_717, 16_750] { plain.draw(at: at * ms, renderNanos: ms) }
        var totals = PlexProbeResults.RenderTotals()
        totals.add(plain.take(restart: false))
        #expect(totals.longestDrawGapMilliseconds == 16_600)
    }

    @Test func aReloadStartsWhereItWasNotAtZero() {
        #expect(PlexProbeReloadPosition.position(current: 61.5, lastKnown: 60) == 61.5)
        #expect(PlexProbeReloadPosition.position(current: nil, lastKnown: 60) == 60)
        #expect(PlexProbeReloadPosition.position(current: .nan, lastKnown: 60) == 60)
        #expect(PlexProbeReloadPosition.position(current: nil, lastKnown: nil) == nil)
    }

    // MARK: The server's transcode sessions

    static let session = "0123456789abcdef0123456789abcdef"

    /// Two sessions: another user's and ours, each with free text the probe must drop.
    static let sessionsJSON = """
        {"MediaContainer":{"size":2,"TranscodeSession":[
          {"key":"/transcode/sessions/fedcba9876543210fedcba9876543210","speed":3.5,"throttled":true,
           "title":"Someone Else's Film","user":"bob"},
          {"key":"/transcode/sessions/\(session)","throttled":false,"complete":false,"progress":12.5,"speed":0.7,
           "maxOffsetAvailable":40.5,"videoDecision":"transcode","audioDecision":"copy",
           "transcodeHwDecoding":"videotoolbox","transcodeHwEncoding":"","transcodeHwFullPipeline":false,
           "transcodeHwRequested":true,"title":"A Secret Title","user":"alice","file":"/media/movies/Secret.mkv",
           "context":"streaming","sourceVideoCodec":"hevc"}]}}
        """

    @Test func theParserKeepsOnlyTheNamedFieldsOfOurSession() throws {
        let outcome = PlexProbeServerSessions.parse(Data(Self.sessionsJSON.utf8), session: Self.session)
        let expected = M.SessionPoll(speed: 0.7, throttled: false, progress: 12.5, maxOffsetAvailable: 40.5,
                                     complete: false, hwDecoding: "videotoolbox", hwEncoding: nil,
                                     hwFullPipeline: false, hwRequested: true, videoDecision: "transcode",
                                     audioDecision: "copy")
        #expect(outcome == .found(expected))
        // What is stored and logged has none of the answer's text.
        var view = M.ServerView()
        view.add(expected, position: 30)
        #expect(view.aheadLastSeconds == 10.5)
        var record = PlexProbeResultsTests.sampleRecord()
        record.title = "x"
        record.server = view
        let line = String(decoding: try PlexProbeResults.line(record), as: UTF8.self)
        let log = M.logLine(mode: "transcode-1080p-8M", playback: M.Playback(), server: view, playlist: nil)
        let panel = M.lines(M.Playback(), server: view, playlist: nil).joined(separator: "\n")
        for text in [line, log, panel] {
            for secret in ["Secret", "alice", "bob", "/media", "streaming", Self.session, "transcode/sessions", "Someone"] {
                #expect(!text.contains(secret), "\(secret)")
            }
        }
        #expect(log.contains("speed min 0.70 last 0.70 mean 0.70"))
    }

    @Test func missingFieldsAndWrongTypesReadAsNothing() {
        func parse(_ fields: String) -> PlexProbeServerSessions.Outcome {
            PlexProbeServerSessions.parse(Data("""
                {"MediaContainer":{"TranscodeSession":[{"key":"/transcode/sessions/\(Self.session)"\(fields)}]}}
                """.utf8), session: Self.session)
        }
        #expect(parse("") == .found(M.SessionPoll()))
        #expect(parse(#","speed":"fast","throttled":"maybe","progress":true,"complete":2,"videoDecision":"sideways","audioDecision":7,"transcodeHwDecoding":"some-gpu""#)
                == .found(M.SessionPoll(hwDecoding: "other", videoDecision: "other")))
        // Strings and 0/1 that are plainly numbers or flags are read.
        #expect(parse(#","speed":"0.9","throttled":"1","complete":0,"videoDecision":"Copy""#)
                == .found(M.SessionPoll(speed: 0.9, throttled: true, complete: false, videoDecision: "copy")))
    }

    @Test func absentOversizedAndUnreadableAnswers() {
        let other = #"{"MediaContainer":{"TranscodeSession":[{"key":"/transcode/sessions/abc","speed":1}]}}"#
        #expect(PlexProbeServerSessions.parse(Data(other.utf8), session: Self.session) == .absent)
        #expect(PlexProbeServerSessions.parse(Data(#"{"MediaContainer":{"size":0}}"#.utf8), session: Self.session) == .absent)
        #expect(PlexProbeServerSessions.parse(Data("<MediaContainer/>".utf8), session: Self.session) == .unreadable)
        #expect(PlexProbeServerSessions.parse(Data(#"{"MediaContainer":{"TranscodeSession":"x"}}"#.utf8),
                                              session: Self.session) == .unreadable)
        let padding = String(repeating: " ", count: PlexProbeServerSessions.maxBodyBytes)
        #expect(PlexProbeServerSessions.parse(Data((Self.sessionsJSON + padding).utf8), session: Self.session) == .unreadable)
    }

    @Test func theSessionsRequestIsAReadOnlyGetWithTheTokenInTheHeader() throws {
        let request = try #require(PlexProbeServerSessions.request(server: PlexProbeFixtures.server,
                                                                   token: PlexProbeFixtures.token, PlexProbeFixtures.client,
                                                                   variant: .baseline))
        #expect(request.httpMethod == "GET")
        #expect(request.url?.absoluteString == "https://pms.example:32400/transcode/sessions")
        #expect(request.value(forHTTPHeaderField: "X-Plex-Token") == PlexProbeFixtures.token)
        #expect(PlexProbeServerSessions.request(server: URL(string: "http://pms.example:32400")!, token: "t",
                                                PlexProbeFixtures.client, variant: .baseline) == nil)
    }

    // MARK: The playlist's shape, the sentence, the record

    @Test func thePlaylistsShapeIsTagsAndCountsOnly() {
        let event = M.PlaylistShape.parse("#EXTM3U\n#EXT-X-PLAYLIST-TYPE:EVENT\n#EXT-X-TARGETDURATION:6\n#EXTINF:6.0,\nhttps://pms.example/a.ts\n#EXTINF:6.0,\nb.ts\n#EXTINF:6.0,\nc.ts\n")
        #expect(event == M.PlaylistShape(endList: false, playlistType: "event", targetDuration: 6, segments: 3))
        #expect(event.summary == "type event · target 6 s · 3 segments · no end list")
        let vod = M.PlaylistShape.parse("#EXTM3U\r\n#EXT-X-PLAYLIST-TYPE:VOD\r\n#EXTINF:1,\r\nx.ts\r\n#EXT-X-ENDLIST\r\n")
        #expect(vod == M.PlaylistShape(endList: true, playlistType: "vod", targetDuration: nil, segments: 1))
        #expect(M.PlaylistShape.parse("#EXTM3U\n#EXT-X-PLAYLIST-TYPE:weird\n#EXT-X-TARGETDURATION:9999999999\n")
                == M.PlaylistShape(endList: false, playlistType: "other", targetDuration: nil, segments: 0))
    }

    @Test func serverBelowRealTimeIsAFixedSentence() {
        var stalled = M.Playback()
        stalled.stalls = M.Stalls(count: 2, totalMilliseconds: 5100, longestMilliseconds: 3000)
        var slow = M.ServerView()
        slow.add(M.SessionPoll(speed: 0.6), position: nil)
        slow.add(M.SessionPoll(speed: 0.8), position: nil)
        #expect(slow.speedMean == 0.7)
        #expect(M.diagnosis(isTranscode: true, playback: stalled, server: slow) == M.belowRealTime)
        #expect(M.belowRealTime == "Server below real time: the transcode stalled while the server converted slower than playback.")
        var fast = M.ServerView()
        fast.add(M.SessionPoll(speed: 1.4), position: nil)
        #expect(M.diagnosis(isTranscode: true, playback: stalled, server: fast) == nil)
        #expect(M.diagnosis(isTranscode: true, playback: M.Playback(), server: slow) == nil)
        #expect(M.diagnosis(isTranscode: false, playback: stalled, server: slow) == nil)
        #expect(M.diagnosis(isTranscode: true, playback: stalled, server: M.ServerView()) == nil)
        // The panel's lines.
        var seeks = stalled
        seeks.seekWaits = M.SeekWaits(count: 1, longestMilliseconds: 16_600, unfinished: 0)
        seeks.cache = M.CacheLead(samples: 2, minSeconds: 0, lastSeconds: 4.2)
        let lines = M.lines(seeks, server: nil, playlist: nil)
        #expect(lines == ["Stalls 2 · 5.1 s · longest 3.0 s", "Seeks 1 · longest 16.6 s", "Cache 4.2 s (min 0.0)"])
        var server = slow
        server.add(M.SessionPoll(speed: 0.7, throttled: false, maxOffsetAvailable: 43, hwDecoding: "videotoolbox",
                                 videoDecision: "transcode"), position: 40)
        server.failedPolls = 1
        #expect(Array(M.lines(M.Playback(), server: server, playlist: nil).suffix(2)) == [
            "Server: speed 0.7 (min 0.6) · throttled no · ahead 3 s · hw decode yes / encode no",
            "Server polls 3 · failed 1 · not listed 0 · mean 0.70 · video transcode",
        ])
    }

    @Test func recordVersionFourRoundTripsAndOldLinesStillRead() throws {
        var record = PlexProbeResultsTests.sampleRecord()
        #expect(record.version == 4)
        var measures = M.Playback()
        measures.stalls = M.Stalls(count: 1, totalMilliseconds: 900, longestMilliseconds: 900)
        measures.lastPosition = 12.5
        record.measures = measures
        record.playlist = M.PlaylistShape(endList: false, playlistType: "event", targetDuration: 1, segments: 2)
        var view = M.ServerView()
        view.add(M.SessionPoll(speed: 0.7, throttled: false), position: nil)
        view.failedPolls = 1
        record.server = view
        record.diagnosis = M.belowRealTime
        let line = try PlexProbeResults.line(record)
        #expect(PlexProbeResults.records(in: line) == [record])
        // A version 2 line (no new fields) still decodes, with none of them.
        var object = try #require(try JSONSerialization.jsonObject(with: line) as? [String: Any])
        for key in ["measures", "playlist", "server", "diagnosis", "audioOutput"] { object.removeValue(forKey: key) }
        object["version"] = 2
        let old = try JSONSerialization.data(withJSONObject: object)
        let decoded = try #require(PlexProbeResults.records(in: old).first)
        #expect(decoded.version == 2)
        #expect(decoded.measures == nil && decoded.server == nil && decoded.playlist == nil && decoded.diagnosis == nil)
    }
}

/// M17 step 4.1c: the model polls the server's transcode sessions while a transcode row plays, and only then.
@MainActor
struct PlexProbeServerPollTests {
    private typealias F = PlexProbeFixtures
    static let base = "\(F.host)/video/:/transcode/universal"
    static let sessionsKey = "GET \(F.host)/transcode/sessions"

    private struct Setup {
        let model: PlexProbeModel
        let server: FakePlexServer
        let player: StubProbePlayer
        let saved: PlexProbeControlsTests.Saved
    }

    private func makeSetup(sessionsStatus: Int = 200) -> Setup {
        let player = StubProbePlayer()
        player.measures.lastPosition = 30
        let server = F.fakeServer()
        let saved = PlexProbeControlsTests.Saved()
        let ids = PlexProbeTranscodeFlowTests.SessionIDs(checkCalls: 1)
        let master = Data(PlexProbeTranscodeFlowTests.master.utf8)
        let media = Data(PlexProbeTranscodeFlowTests.media.utf8)
        let sessions = Data(PlexProbeMeasuresTests.sessionsJSON.utf8)
        server.on("GET \(Self.base)/decision", json: PlexProbeTranscodeTests.decisionJSON)
        server.on("GET \(Self.base)/start.m3u8") { _ in (master, 200) }
        server.on("GET \(Self.base)/session/abc/base/index.m3u8") { _ in (media, 200) }
        server.on("GET \(Self.base)/stop", json: "{}")
        server.on(Self.sessionsKey) { _ in (sessions, sessionsStatus) }
        let model = PlexProbeModel(environment: PlexProbeModel.Environment(
            server: { (F.server, F.token) }, client: F.client, network: server.network, makePlayer: { player },
            saveRecord: { saved.records.append($0) }, statsInterval: .seconds(3600), sleep: { _ in },
            makeSessionID: ids.next, serverPollInterval: .milliseconds(10)))
        return Setup(model: model, server: server, player: player, saved: saved)
    }

    /// Plays the first SDR file to its first frame; with `request`, then that transcode row to its first frame.
    private func play(_ setup: Setup, transcode request: PlexProbeTranscode.Request? = .video1080p8M) async {
        let model = setup.model
        model.open()
        await model.loadTask?.value
        _ = model.handle(.right)
        _ = model.handle(.select)
        await model.playTask?.value
        setup.player.onEvent?(.playing(milliseconds: 5))
        guard let request else { return }
        _ = model.handle(.menu)
        guard model.overlay == .menu, let target = model.menuItems.firstIndex(of: .transcode(request)) else {
            Issue.record("the options menu didn't open")
            return
        }
        for _ in 0..<model.menuItems.count where model.menuIndex < target { _ = model.handle(.down) }
        _ = model.handle(.select)
        await model.playTask?.value
        setup.player.onEvent?(.playing(milliseconds: 900))
    }

    private func waitForPolls(_ setup: Setup, atLeast count: Int) async -> Int {
        let deadline = Date().addingTimeInterval(3)
        while setup.server.count(Self.sessionsKey) < count, Date() < deadline {
            try? await Task.sleep(for: .milliseconds(5))
        }
        return setup.server.count(Self.sessionsKey)
    }

    /// No new poll goes out for a while.
    private func pollsStopped(_ setup: Setup) async -> Bool {
        try? await Task.sleep(for: .milliseconds(30))
        let before = setup.server.count(Self.sessionsKey)
        try? await Task.sleep(for: .milliseconds(100))
        return setup.server.count(Self.sessionsKey) == before
    }

    @Test func aDirectPlaybackNeverPolls() async {
        let setup = makeSetup()
        await play(setup, transcode: nil)
        #expect(setup.model.playback == .playing)
        try? await Task.sleep(for: .milliseconds(100))
        #expect(setup.server.count(Self.sessionsKey) == 0)
        #expect(setup.model.serverView == nil)
        #expect(setup.model.serverPollTask == nil)
    }

    @Test func aTranscodePollsWithTheRowsHeadersAndBackStopsIt() async throws {
        let setup = makeSetup()
        await play(setup)
        let model = setup.model
        #expect(model.playlistShape == PlexProbeMeasures.PlaylistShape(endList: true, playlistType: "none",
                                                                      targetDuration: 1, segments: 2))
        #expect(await waitForPolls(setup, atLeast: 3) >= 3)
        let poll = try #require(setup.server.requests.last { PlexProbeServerPollTests.isSessionsPoll($0) })
        #expect(poll.httpMethod == "GET")
        #expect(poll.value(forHTTPHeaderField: "X-Plex-Token") == F.token)
        #expect(!(poll.url?.absoluteString.contains(F.token) ?? true))
        let view = try #require(model.serverView)
        #expect(view.polls >= 3)
        #expect(view.speedLast == 0.7 && view.throttledLast == false && view.aheadLastSeconds == 10.5)
        #expect((model.record?.server?.polls ?? 0) >= 3)
        _ = model.handle(.back)
        #expect(await pollsStopped(setup))
        #expect(model.serverPollTask == nil)
        // The verdict: the record keeps the server's view and the playlist's shape.
        _ = model.handle(.select)
        let saved = try #require(setup.saved.records.last)
        #expect(saved.mode == "transcode-1080p-8M")
        #expect((saved.server?.polls ?? 0) >= 3)
        #expect(saved.playlist?.segments == 2)
        #expect(saved.measures != nil)
        #expect(saved.diagnosis == nil, "no stalls")
    }

    @Test func aStallingTranscodeBelowRealTimeSaysSo() async throws {
        let setup = makeSetup()
        setup.player.measures.stalls = PlexProbeMeasures.Stalls(count: 2, totalMilliseconds: 5100, longestMilliseconds: 3000)
        await play(setup)
        #expect(await waitForPolls(setup, atLeast: 2) >= 2)
        _ = setup.model.handle(.back)
        _ = setup.model.handle(.select)
        let saved = try #require(setup.saved.records.last)
        #expect(saved.measures?.stalls.count == 2)
        #expect(saved.diagnosis == PlexProbeMeasures.belowRealTime)
        #expect(setup.model.notice?.hasSuffix(PlexProbeMeasures.belowRealTime) == true)
    }

    @Test func mpvFailingOrHomeStopsThePolling() async {
        let failed = makeSetup()
        await play(failed)
        #expect(await waitForPolls(failed, atLeast: 1) >= 1)
        failed.player.onEvent?(.failed("[ffmpeg] hls: read error"))
        #expect(await pollsStopped(failed))
        let home = makeSetup()
        await play(home)
        #expect(await waitForPolls(home, atLeast: 1) >= 1)
        home.model.close()
        #expect(await pollsStopped(home))
        #expect(home.saved.records.last?.server != nil)
    }

    @Test func failedPollsAreCountedAndThePollingGivesUp() async throws {
        let setup = makeSetup(sessionsStatus: 403)
        await play(setup)
        let limit = PlexProbeModel.maxServerFailuresInARow
        #expect(await waitForPolls(setup, atLeast: limit) == limit)
        #expect(await pollsStopped(setup))
        #expect(setup.server.count(Self.sessionsKey) == limit)
        let view = try #require(setup.model.serverView)
        #expect(view.failedPolls == limit && view.polls == 0)
        // The playback goes on.
        #expect(setup.model.playback == .playing)
    }

    nonisolated static func isSessionsPoll(_ request: URLRequest) -> Bool {
        request.url?.path() == "/transcode/sessions"
    }
}

/// M17 step 4.4: where each playback's sound went, in the record and on the stats panel; the log gets a class word.
@MainActor
struct PlexProbeAudioOutputTests {
    private typealias F = PlexProbeFixtures
    private typealias A = PlexProbeAudioOutput

    @Test func theClassWordAndThePanelText() {
        let hdmi = A(properties: ["audio-device": "auto", "audio-out-params/channel-count": "8",
                                  "audio-out-params/hr-channels": "7.1"],
                     systemDevice: "AVR-X3800H", systemTransport: "HDMI")
        #expect(hdmi.channels == 8 && hdmi.layout == "7.1" && hdmi.usesSystemDefault)
        #expect(hdmi.logClass == "hdmi")
        #expect(hdmi.logText == "audio out hdmi 8 ch")
        #expect(hdmi.panelText == "AVR-X3800H (HDMI)")
        let speakers = A(properties: ["audio-out-params/channel-count": "2"], systemDevice: "Mac mini Speakers",
                         systemTransport: "built-in")
        #expect(speakers.logText == "audio out built-in 2 ch")
        #expect(A(properties: [:], systemDevice: "Headphones", systemTransport: "USB").logText == "audio out other ? ch")
        #expect(A(properties: [:], systemDevice: nil, systemTransport: nil).logClass == "other")
        #expect(A(properties: [:], systemDevice: nil, systemTransport: nil).panelText == nil)
        // A device mpv was given: its own name on the panel, "other" in the log, whatever macOS's default is.
        let given = A(properties: ["audio-device": "coreaudio/AppleHDMI:1"], systemDevice: "Mac mini Speakers",
                      systemTransport: "built-in")
        #expect(!given.usesSystemDefault && given.logClass == "other")
        #expect(given.panelText == "device coreaudio/AppleHDMI:1")
        // The log text never names a device.
        #expect(!hdmi.logText.contains("AVR") && !given.logText.contains("AppleHDMI"))
    }

    @Test func eachPlaybackRecordsTheDeviceAndThePanelShowsIt() async {
        let player = StubProbePlayer()
        player.snapshotToReturn.properties["audio-device"] = "auto"
        player.snapshotToReturn.properties["audio-out-params/hr-channels"] = "7.1"
        let server = F.fakeServer()
        server.on("GET \(F.host)/video/:/transcode/universal/decision", json: """
            {"MediaContainer":{"generalDecisionCode":1000,"generalDecisionText":"Direct play OK.",
              "directPlayDecisionCode":1000,"Metadata":[{"Media":[{"Part":[{"decision":"directplay"}]}]}]}}
            """)
        var saved: [PlexProbeResults.Record] = []
        let model = PlexProbeModel(environment: PlexProbeModel.Environment(
            server: { (F.server, F.token) }, client: F.client, network: server.network, makePlayer: { player },
            displayModes: StubDisplayModes(), saveRecord: { saved.append($0) }, statsInterval: .seconds(3600),
            audioOutputDevice: { ("AVR-X3800H", "HDMI") }))
        model.open()
        await model.loadTask?.value
        let index = model.classes.firstIndex { !$0.isNone }!
        for _ in 0..<index { _ = model.handle(.down) }
        _ = model.handle(.right)
        _ = model.handle(.select)
        await model.playTask?.value
        player.onEvent?(.playing(milliseconds: 420))
        await model.refreshStats()
        let expected = A(properties: player.snapshotToReturn.properties, systemDevice: "AVR-X3800H",
                         systemTransport: "HDMI")
        #expect(model.audioOutput == expected)
        #expect(model.audioOutput?.channels == 8 && model.audioOutput?.layout == "7.1")
        let lines = PlexProbeView.statsLines(model.snapshot, firstFrame: 420, decision: nil, paused: false,
                                             audioOutput: model.audioOutput)
        #expect(lines.contains { $0.hasPrefix("Audio out: coreaudio") && $0.hasSuffix("AVR-X3800H (HDMI)") })
        _ = model.handle(.back)
        _ = model.handle(.back)
        #expect(saved.last?.audioOutput == expected)
        #expect(saved.last?.mpv["audio-device"] == "auto")
    }
}
#endif
