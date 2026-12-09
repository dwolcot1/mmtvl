#if MMTVL_DEV || DEBUG
import Foundation
import Network
import Testing
@testable import MMTVL

/// M17 step 2.4: the transcode check's requests and the playlist origin rule (pure), and its flow with a fake server
/// and a stub player (no mpv, no network). Made-up hosts only.
struct PlexProbeTranscodeTests {
    private typealias F = PlexProbeFixtures
    private typealias T = PlexProbeTranscode
    static let session = "0123456789abcdef0123456789abcdef"

    @Test func requestsCarryTheTokenInTheHeaderOnly() throws {
        for request in T.Request.allCases {
            let decision = try #require(T.decisionRequest(server: F.server, token: F.token, F.client, request,
                                                          ratingKey: "101", mediaIndex: 1, container: "mkv",
                                                          session: Self.session))
            let start = try #require(T.startRequest(server: F.server, token: F.token, F.client, request,
                                                    ratingKey: "101", mediaIndex: 1, container: "mkv",
                                                    session: Self.session))
            #expect(decision.url?.path() == "/video/:/transcode/universal/decision")
            #expect(start.url?.path() == "/video/:/transcode/universal/start.m3u8")
            for urlRequest in [decision, start] {
                #expect(urlRequest.httpMethod == "GET")
                #expect(urlRequest.value(forHTTPHeaderField: "X-Plex-Token") == F.token)
                #expect(!(urlRequest.url?.absoluteString.contains(F.token) ?? true))
                #expect(urlRequest.value(forHTTPHeaderField: "X-Plex-Session-Identifier") == Self.session)
                #expect(urlRequest.value(forHTTPHeaderField: "X-Plex-Client-Profile-Extra")
                        == T.profileExtra(request, container: "mkv").joined(separator: "+"))
                let items = URLComponents(url: urlRequest.url!, resolvingAgainstBaseURL: false)?.queryItems ?? []
                func value(_ name: String) -> String? { items.first { $0.name == name }?.value }
                #expect(value("path") == "/library/metadata/101")
                #expect(value("mediaIndex") == "1")
                #expect(value("protocol") == "hls")
                #expect(value("session") == Self.session)
                #expect(value("directPlay") == "0")
            }
            // The decision and the start ask the same thing.
            #expect(decision.url?.query() == start.url?.query())
        }
        let stop = try #require(T.stopRequest(server: F.server, token: F.token, F.client, session: Self.session))
        #expect(stop.url?.path() == "/video/:/transcode/universal/stop")
        #expect(stop.url?.query() == "session=\(Self.session)")
        #expect(stop.value(forHTTPHeaderField: "X-Plex-Token") == F.token)
    }

    @Test func eachRequestAsksForItsOwnLimit() {
        func query(_ request: T.Request) -> [String: String] {
            Dictionary(T.queryItems(request, ratingKey: "1", mediaIndex: 0, session: Self.session)
                .map { ($0.name, $0.value ?? "") }, uniquingKeysWith: { a, _ in a })
        }
        #expect(query(.video1080p8M)["videoResolution"] == "1920x1080")
        #expect(query(.video1080p8M)["maxVideoBitrate"] == "8000")
        #expect(T.profileExtra(.video1080p8M, container: nil).contains { $0.contains("name=video.height&value=1080") })
        #expect(query(.audio6chAC3)["directStreamAudio"] == "0")
        #expect(T.profileExtra(.audio6chAC3, container: nil)
                == ["add-transcode-target-codec(type=videoProfile&context=streaming&protocol=hls&videoCodec=h264&audioCodec=ac3)",
                    "add-limitation(scope=videoAudioCodec&scopeName=*&type=upperBound&name=audio.channels&value=6&isRequired=true)"])
        #expect(T.profileExtra(.refusesContainer, container: "mkv")
                == ["add-limitation(scope=videoContainer&scopeName=*&type=notMatch&name=media.container&value=mkv&isRequired=true)"])
        // Only letters and digits of the container go into the directive.
        #expect(T.profileExtra(.refusesContainer, container: "m)k&v")[0].contains("value=mkv&"))
    }

    @Test func badKeysAndSessionsMakeNoRequest() {
        #expect(T.decisionRequest(server: F.server, token: F.token, F.client, .audio6chAC3, ratingKey: "1/../2",
                                  mediaIndex: 0, container: nil, session: Self.session) == nil)
        #expect(T.startRequest(server: F.server, token: F.token, F.client, .audio6chAC3, ratingKey: "1",
                               mediaIndex: 0, container: nil, session: "x&y=1") == nil)
        #expect(T.stopRequest(server: F.server, token: F.token, F.client, session: "") == nil)
        #expect(T.isSessionID(T.makeSessionID()))
    }

    @Test func playlistURIsAreAllFound() {
        let text = """
            #EXTM3U
            #EXT-X-MEDIA:TYPE=AUDIO,GROUP-ID="a",URI="audio/index.m3u8"
            #EXT-X-KEY:METHOD=AES-128,URI="https://keys.example/k"
            #EXT-X-STREAM-INF:BANDWIDTH=8000000
            session/abc/base/index.m3u8

            """
        #expect(T.uris(in: text) == ["audio/index.m3u8", "https://keys.example/k", "session/abc/base/index.m3u8"])
    }

    @Test func theOriginIsTheServersSchemeHostAndPort() throws {
        let server = try #require(URL(string: "https://pms.example:32400"))
        func check(_ text: String) -> Bool { T.isServersOrigin(URL(string: text)!, server: server) }
        #expect(check("https://pms.example:32400/video/x.ts"))
        #expect(check("https://PMS.example:32400/video/x.ts"))
        #expect(!check("http://pms.example:32400/video/x.ts"))
        #expect(!check("https://pms.example/video/x.ts"))
        #expect(!check("https://pms.example:32401/video/x.ts"))
        #expect(!check("https://other.example:32400/video/x.ts"))
        #expect(!check("https://pms.example.other.example:32400/x"))
        #expect(!check("https://user@pms.example:32400/x"))
        let defaultPort = try #require(URL(string: "https://pms.example"))
        #expect(T.isServersOrigin(URL(string: "https://pms.example:443/x")!, server: defaultPort))
    }

    @Test func aPlaylistNamingAnotherOriginIsRefused() throws {
        let base = try #require(URL(string: "https://pms.example:32400/video/:/transcode/universal/session/abc/base/index.m3u8"))
        let good = "#EXTM3U\n#EXTINF:1.0,\n00000.ts\n#EXTINF:1.0,\n/video/:/transcode/universal/session/abc/base/00001.ts\n"
        let urls = try T.checkedURIs(in: good, base: base, server: F.server)
        #expect(urls.map(\.absoluteString) == [
            "https://pms.example:32400/video/:/transcode/universal/session/abc/base/00000.ts",
            "https://pms.example:32400/video/:/transcode/universal/session/abc/base/00001.ts",
        ])
        for bad in ["https://cdn.example/00000.ts", "//other.example/00000.ts", "http://pms.example:32400/x.ts",
                    "https://pms.example:443/x.ts", "file:///etc/passwd", "data:,x", "https://192.0.2.7:32400/x.ts"] {
            #expect(throws: T.PlaylistError.otherOrigin, "\(bad)") {
                try T.checkedURIs(in: "#EXTM3U\n#EXTINF:1.0,\n\(bad)\n", base: base, server: F.server)
            }
        }
        #expect(throws: T.PlaylistError.otherOrigin) {
            try T.checkedURIs(in: "#EXTM3U\n#EXT-X-MAP:URI=\"https://cdn.example/init.mp4\"\n", base: base, server: F.server)
        }
        #expect(throws: T.PlaylistError.notAPlaylist) { try T.checkedURIs(in: "<html>", base: base, server: F.server) }
    }

    /// Security low a (S2): FFmpeg reads an unquoted `URI=` too, so one is never taken as checked.
    @Test func anUnquotedURIIsRefused() throws {
        let base = try #require(URL(string: "https://pms.example:32400/video/:/transcode/universal/session/abc/base/index.m3u8"))
        for tag in ["#EXT-X-KEY:METHOD=AES-128,URI=https://evil.example/k", "#EXT-X-MAP:URI=https://evil.example/init.mp4",
                    "#EXT-X-MAP:URI=init.mp4", "#EXT-X-KEY:METHOD=AES-128,URI=\"https://pms.example:32400/k"] {
            #expect(throws: T.PlaylistError.otherOrigin, "\(tag)") {
                try T.checkedURIs(in: "#EXTM3U\n\(tag)\n#EXTINF:1.0,\n00000.ts\n", base: base, server: F.server)
            }
        }
        // A quoted URI on the server's origin still passes.
        #expect(try T.checkedURIs(in: "#EXTM3U\n#EXT-X-MAP:URI=\"init.mp4\"\n", base: base, server: F.server).count == 1)
    }

    /// Security low b (S3): FFmpeg ends a line at NUL, Swift's split doesn't; any control character but CR, LF and tab
    /// refuses the playlist.
    @Test func aPlaylistWithControlCharactersIsRefused() throws {
        let base = try #require(URL(string: "https://pms.example:32400/video/:/transcode/universal/session/abc/base/index.m3u8"))
        #expect(throws: T.PlaylistError.controlCharacter) {
            try T.checkedURIs(in: "#EXTM3U\nseg0.ts\u{0}#EXTINF:1,\u{0}https://evil.example/x\n", base: base, server: F.server)
        }
        for character in ["\u{1}", "\u{B}", "\u{C}", "\u{1B}", "\u{7F}", "\u{85}"] {
            #expect(throws: T.PlaylistError.controlCharacter) {
                try T.checkedURIs(in: "#EXTM3U\n#EXTINF:1.0,\nseg\(character)0.ts\n", base: base, server: F.server)
            }
        }
        // CR, LF and tab are fine.
        #expect(try T.checkedURIs(in: "#EXTM3U\r\n#EXTINF:1.0,\t\r\n00000.ts\r\n", base: base, server: F.server).count == 1)
        // The master playlist goes through the same check.
        #expect(throws: T.PlaylistError.controlCharacter) {
            try T.mediaPlaylistURL(master: "#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=1\nindex.m3u8\u{0}https://evil.example/\n",
                                   base: base, server: F.server)
        }
    }

    /// Security low (S4): the stop never goes out unencrypted, whoever builds or sends it.
    @Test func stopsAreHTTPSOnly() throws {
        let plain = try #require(URL(string: "http://192.0.2.10:32400"))
        #expect(T.stopRequest(server: plain, token: F.token, F.client, session: PlexProbeTranscodeTests.session) == nil)
        var request = URLRequest(url: try #require(URL(string: "http://192.0.2.10:32400/video/:/transcode/universal/stop?session=x")))
        request.setValue(F.token, forHTTPHeaderField: "X-Plex-Token")
        #expect(PlexProbeNetwork.sendBlocking(request, timeout: 0.1) == false)
    }

    @Test func theMasterNamesTheMediaPlaylist() throws {
        let start = try #require(URL(string: "https://pms.example:32400/video/:/transcode/universal/start.m3u8?session=x"))
        let master = "#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=8000000,RESOLUTION=1920x1080\nsession/abc/base/index.m3u8\n"
        #expect(try T.mediaPlaylistURL(master: master, base: start, server: F.server).absoluteString
                == "https://pms.example:32400/video/:/transcode/universal/session/abc/base/index.m3u8")
        #expect(throws: T.PlaylistError.noMediaPlaylist) {
            try T.mediaPlaylistURL(master: "#EXTM3U\n", base: start, server: F.server)
        }
    }

    @Test func mpvGetsTheTokenPerFileWithReferencesOn() throws {
        let url = try #require(URL(string: "https://pms.example:32400/video/:/transcode/universal/session/abc/base/index.m3u8"))
        let command = try #require(T.loadCommand(url: url, token: F.token))
        let header = "X-Plex-Token: \(F.token)"
        #expect(command == ["loadfile", url.absoluteString, "replace", "-1",
                            "http-header-fields=%\(header.utf8.count)%\(header),stream-lavf-o=max_redirects=0,access-references=yes,"
                            + "demuxer=lavf,demuxer-lavf-format=hls"])
        #expect(T.loadCommand(url: URL(string: "http://pms.example:32400/x.m3u8")!, token: F.token) == nil)
        #expect(T.loadCommand(url: url, token: "a,b") == nil)
        // A direct part's load keeps references off.
        #expect(PlexProbeOptions.loadOptions(token: F.token)?.contains("access-references=no") == true)
    }

    @Test func theDecisionIsShownPerStream() throws {
        let decision = try PlexProbeAPI.decodeDecision(Data(Self.decisionJSON.utf8))
        #expect(decision.streamDecisions == [
            PlexProbeModels.StreamDecision(streamType: 1, codec: "h264", decision: "transcode"),
            PlexProbeModels.StreamDecision(streamType: 2, codec: "aac", decision: "copy"),
        ])
        #expect(T.summary(decision)
                == "Decision: transcode · video h264 transcode · audio aac copy · Video is transcoded to 1080p. · Playback is possible.")
    }

    nonisolated static let decisionJSON = """
        {"MediaContainer":{"generalDecisionCode":1001,"generalDecisionText":"Playback is possible.",
          "transcodeDecisionCode":1001,"transcodeDecisionText":"Video is transcoded to 1080p.",
          "Metadata":[{"Media":[{"Part":[{"decision":"transcode","Stream":[
            {"streamType":1,"codec":"h264","decision":"transcode"},{"streamType":2,"codec":"aac","decision":"copy"},
            {"streamType":3,"codec":"srt"}]}]}]}]}}
        """
}

/// M17 step 2.4: the transcode check's flow in the probe model.
@MainActor
struct PlexProbeTranscodeFlowTests {
    private typealias F = PlexProbeFixtures
    static let session = "0123456789abcdef0123456789abcdef"
    static let base = "\(F.host)/video/:/transcode/universal"
    static let master = "#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=8000000\nsession/abc/base/index.m3u8\n"
    static let media = "#EXTM3U\n#EXT-X-TARGETDURATION:1\n#EXTINF:1.0,\n00000.ts\n#EXTINF:1.0,\n00001.ts\n#EXT-X-ENDLIST\n"

    final class Stops { var blocking: [URLRequest] = [] }

    /// Step 4.1b fix round: the decision check's own sessions (and their stops) use `checkSession`; these tests count
    /// the transcode session's stops only.
    static let checkSession = "ffffffffffffffffffffffffffffffff"

    static func sessionStops(_ server: FakePlexServer) -> Int {
        server.requests.filter { $0.url?.path().hasSuffix("/stop") == true && $0.url?.query() == "session=\(session)" }.count
    }

    /// The check's ids first (one per variant asked), then the transcode's.
    final class SessionIDs: @unchecked Sendable {
        var checkCalls: Int
        init(checkCalls: Int) { self.checkCalls = checkCalls }
        func next() -> String {
            guard checkCalls > 0 else { return PlexProbeTranscodeFlowTests.session }
            checkCalls -= 1
            return PlexProbeTranscodeFlowTests.checkSession
        }
    }

    private struct Setup {
        let model: PlexProbeModel
        let server: FakePlexServer
        let player: StubProbePlayer
        let stops: Stops
        let saved: PlexProbeControlsTests.Saved
    }

    /// Holds `start.m3u8` until `open()` (QA Q1, Q2). `arrived` once the request is held.
    actor Gate {
        private var waiters: [CheckedContinuation<Void, Never>] = []
        private var isOpen = false
        private(set) var arrived = false
        func wait() async {
            arrived = true
            guard !isOpen else { return }
            await withCheckedContinuation { waiters.append($0) }
        }
        func open() {
            isOpen = true
            waiters.forEach { $0.resume() }
            waiters = []
        }
    }

    private func makeSetup(master: String = master, media: String = media, startStatus: Int = 200,
                           holdStart: Gate? = nil) -> Setup {
        let player = StubProbePlayer()
        let server = F.fakeServer()
        let fake = server.network
        let network = holdStart.map { gate in
            PlexNetwork { request in
                if request.url?.path().hasSuffix("/start.m3u8") == true { await gate.wait() }
                return try await fake.send(request)
            }
        } ?? fake
        let stops = Stops()
        let saved = PlexProbeControlsTests.Saved()
        // The fixture's decision converts, so the check asks one variant.
        let ids = SessionIDs(checkCalls: 1)
        server.on("GET \(Self.base)/decision", json: PlexProbeTranscodeTests.decisionJSON)
        server.on("GET \(Self.base)/start.m3u8") { _ in (Data(master.utf8), startStatus) }
        server.on("GET \(Self.base)/session/abc/base/index.m3u8") { _ in (Data(media.utf8), 200) }
        server.on("GET \(Self.base)/stop", json: "{}")
        let model = PlexProbeModel(environment: PlexProbeModel.Environment(
            server: { (F.server, F.token) }, client: F.client, network: network, makePlayer: { player },
            saveRecord: { saved.records.append($0) }, statsInterval: .seconds(3600),
            sendStopNow: { stops.blocking.append($0) }, sleep: { _ in }, makeSessionID: ids.next))
        return Setup(model: model, server: server, player: player, stops: stops, saved: saved)
    }

    /// Plays the first SDR file to its first frame, then picks a transcode request from the menu, and waits for it.
    private func transcode(_ request: PlexProbeTranscode.Request, _ setup: Setup) async {
        await pick(request, setup)
        await setup.model.playTask?.value
    }

    /// The same, without waiting for the transcode's task (its `start.m3u8` may be held).
    private func pick(_ request: PlexProbeTranscode.Request, _ setup: Setup) async {
        let model = setup.model
        model.open()
        await model.loadTask?.value
        _ = model.handle(.right)
        _ = model.handle(.select)
        await model.playTask?.value
        setup.player.onEvent?(.playing(milliseconds: 5))
        _ = model.handle(.menu)
        // Bounded: a menu that didn't open must fail the test, not spin on the main actor.
        guard model.overlay == .menu, let target = model.menuItems.firstIndex(of: .transcode(request)) else {
            Issue.record("the options menu didn't open")
            return
        }
        for _ in 0..<model.menuItems.count where model.menuIndex < target { _ = model.handle(.down) }
        #expect(model.menuIndex == target)
        _ = model.handle(.select)
    }

    /// Waits (bounded) until the held `start.m3u8` has arrived.
    private func startArrived(_ gate: Gate) async -> Bool {
        let deadline = Date().addingTimeInterval(2)
        while await !gate.arrived, Date() < deadline { try? await Task.sleep(for: .milliseconds(5)) }
        return await gate.arrived
    }

    private func stopCount(_ setup: Setup) async -> Int {
        let deadline = Date().addingTimeInterval(2)
        while Self.sessionStops(setup.server) == 0, Date() < deadline { await Task.yield() }
        return Self.sessionStops(setup.server)
    }

    @Test func aRequestShowsTheDecisionThenPlaysTheCheckedPlaylist() async throws {
        let setup = makeSetup()
        await transcode(.video1080p8M, setup)
        let model = setup.model
        #expect(model.decisionText?.hasPrefix("Decision: transcode · video h264 transcode") == true)
        let stream = try #require(setup.player.streams.first)
        #expect(stream.url.absoluteString == "https://pms.example:32400/video/:/transcode/universal/session/abc/base/index.m3u8")
        #expect(stream.token == F.token)
        #expect(stream.session == Self.session)
        // The direct playback before it was saved (no verdict), and the new one is the transcode's.
        #expect(setup.saved.records.map(\.mode) == ["direct"])
        #expect(setup.saved.records.first?.ended == "transcode check")
        #expect(model.record?.mode == "transcode-1080p-8M")
        #expect(model.record?.decision?.generalCode == 1001)
        #expect(model.transcodeSession?.id == Self.session)
        // Every request had the token in the header only.
        for request in setup.server.requests {
            #expect(!(request.url?.absoluteString.contains(F.token) ?? true))
        }
        // Back: the session is stopped; the verdict sheet follows.
        setup.player.onEvent?(.playing(milliseconds: 900))
        _ = model.handle(.back)
        #expect(model.overlay == .verdict)
        #expect(await stopCount(setup) == 1)
        let stop = try #require(setup.server.requests.last { $0.url?.path().hasSuffix("/stop") == true })
        #expect(stop.url?.query() == "session=\(Self.session)")
        #expect(model.transcodeSession == nil)
    }

    @Test func aMasterNamingAnotherOriginIsNeverLoaded() async {
        let setup = makeSetup(master: "#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=1\nhttps://cdn.example/index.m3u8\n")
        await transcode(.audio6chAC3, setup)
        #expect(setup.player.streams.isEmpty)
        #expect(setup.model.playback == .failed("The server's playlist names another address; not played."))
        #expect(await stopCount(setup) == 1)
        #expect(setup.server.count("GET cdn.example/index.m3u8") == 0)
    }

    @Test func aSegmentOnAnotherOriginIsNeverLoaded() async {
        let setup = makeSetup(media: "#EXTM3U\n#EXTINF:1.0,\nhttps://cdn.example/00000.ts\n")
        await transcode(.audio6chAC3, setup)
        #expect(setup.player.streams.isEmpty)
        #expect(setup.model.playback == .failed("The server's playlist names another address; not played."))
        #expect(await stopCount(setup) == 1)
    }

    @Test func theServersErrorIsShownAndTheSessionStopped() async {
        let setup = makeSetup(startStatus: 400)
        await transcode(.refusesContainer, setup)
        #expect(setup.model.playback == .failed("The server answered 400 to start.m3u8."))
        #expect(setup.model.decisionText != nil)
        #expect(await stopCount(setup) == 1)
        // Back: the failed record is saved; no second stop.
        _ = setup.model.handle(.back)
        #expect(setup.saved.records.last?.mode == "transcode-no-container")
        #expect(setup.saved.records.last?.ended == "failed")
        try? await Task.sleep(for: .milliseconds(50))
        #expect(Self.sessionStops(setup.server) == 1)
    }

    @Test func aPlaylistThatNeverComesStopsTheSession() async {
        let setup = makeSetup()
        setup.server.on("GET \(Self.base)/session/abc/base/index.m3u8", status: 404, json: "{}")
        await transcode(.video1080p8M, setup)
        #expect(setup.server.count("GET \(Self.base)/session/abc/base/index.m3u8") == PlexProbeTranscode.playlistAttempts)
        #expect(setup.model.playback == .failed("The transcode's playlist didn't come (the server answered 404)."))
        #expect(await stopCount(setup) == 1)
    }

    @Test func aRefusedDecisionStartsNothing() async {
        let setup = makeSetup()
        // The direct playback's decisions (same path: step 4.1b's check, then the direct one) are answered; the
        // transcode's is refused.
        setup.server.on("GET \(Self.base)/decision") { call in
            call <= 2 ? (Data(PlexProbeTranscodeTests.decisionJSON.utf8), 200) : (Data("{}".utf8), 401)
        }
        await transcode(.video1080p8M, setup)
        #expect(setup.server.count("GET \(Self.base)/decision") == 3)
        #expect(setup.model.playback == .failed("Plex refused the sign-in. Sign in again in Settings → Plex."))
        #expect(setup.server.count("GET \(Self.base)/start.m3u8") == 0)
        #expect(setup.model.transcodeSession == nil)
        try? await Task.sleep(for: .milliseconds(50))
        #expect(Self.sessionStops(setup.server) == 0)
    }

    @Test func theEndHomeAndMpvFailuresStopTheSession() async {
        // The end.
        let ended = makeSetup()
        await transcode(.video1080p8M, ended)
        ended.player.onEvent?(.playing(milliseconds: 1))
        ended.player.onEvent?(.ended)
        #expect(await stopCount(ended) == 1)
        // Home (not quitting: through the network, not waited for).
        let home = makeSetup()
        await transcode(.video1080p8M, home)
        home.model.close()
        #expect(await stopCount(home) == 1)
        #expect(home.stops.blocking.isEmpty)
        // mpv fails.
        let failed = makeSetup()
        await transcode(.video1080p8M, failed)
        failed.player.onEvent?(.failed("[ffmpeg] hls: no segments"))
        #expect(await stopCount(failed) == 1)
    }

    /// QA Q1: quitting while `start.m3u8` is in flight sends the waited-for stop twice (the first may reach the server
    /// before the start), and nothing is loaded when the start answers afterwards.
    @Test func quittingDuringTheStartStopsTwice() async throws {
        let gate = Gate()
        let setup = makeSetup(holdStart: gate)
        await pick(.video1080p8M, setup)
        #expect(await startArrived(gate))
        #expect(setup.model.startInFlight?.id == Self.session)
        setup.model.close(blocking: true)
        #expect(setup.stops.blocking.count == 2)
        #expect(setup.stops.blocking.allSatisfy { $0.url?.query() == "session=\(Self.session)" })
        await gate.open()
        await setup.model.playTask?.value
        #expect(setup.player.streams.isEmpty)
        #expect(setup.model.transcodeSession == nil)
    }

    /// QA Q2: Back while `start.m3u8` is held stops the session (through the network, not waited for); when the start
    /// answers, its stop goes out again and nothing reaches the player.
    @Test func backDuringTheStartStopsTheSession() async throws {
        let gate = Gate()
        let setup = makeSetup(holdStart: gate)
        await pick(.audio6chAC3, setup)
        #expect(await startArrived(gate))
        _ = setup.model.handle(.back)
        #expect(setup.model.playback == .none)
        #expect(await stopCount(setup) >= 1)
        #expect(setup.stops.blocking.isEmpty)
        await gate.open()
        await setup.model.playTask?.value
        let deadline = Date().addingTimeInterval(2)
        while Self.sessionStops(setup.server) < 2, Date() < deadline { await Task.yield() }
        #expect(Self.sessionStops(setup.server) == 2, "once at Back, once after the start answered")
        #expect(setup.server.count("GET \(Self.base)/session/abc/base/index.m3u8") == 0)
        #expect(setup.player.streams.isEmpty)
        #expect(setup.saved.records.last?.mode == "transcode-ac3-6ch")
        // Home afterwards sends nothing more.
        setup.model.close()
        try? await Task.sleep(for: .milliseconds(50))
        #expect(Self.sessionStops(setup.server) == 2)
    }

    @Test func quittingWaitsForTheStop() async throws {
        let setup = makeSetup()
        await transcode(.audio6chAC3, setup)
        setup.model.close(blocking: true)
        let stop = try #require(setup.stops.blocking.first)
        #expect(setup.stops.blocking.count == 1)
        #expect(stop.url?.query() == "session=\(Self.session)")
        #expect(stop.value(forHTTPHeaderField: "X-Plex-Token") == F.token)
        try? await Task.sleep(for: .milliseconds(50))
        #expect(Self.sessionStops(setup.server) == 0, "sent once, the waiting way")
    }
}

/// M17 step 2.4 with a real core (`vo=null`, `ao=null`) and loopback listeners: what mpv does with a transcode load's
/// options once it has the (already checked) media playlist. Plain http on 127.0.0.1, so the same per-file options as
/// `PlexProbeTranscode.loadCommand` are given by hand (it refuses anything but https).
@Suite(.serialized)
struct PlexProbeTranscodeLoopbackTests {
    /// Answers by path: `/index.m3u8` a media playlist naming `/seg0.ts` and `/seg1.ts` on the same origin; `/seg0.ts`
    /// a redirect to the other listener; everything else 404.
    nonisolated final class PathListener: @unchecked Sendable {
        private let listener: NWListener
        private let lock = NSLock()
        private var _heads: [String] = []
        private let queue = DispatchQueue(label: "PlexProbeTranscodeLoopbackTests.listener")
        var redirectTarget: UInt16 = 0

        init() throws {
            let parameters = NWParameters.tcp
            parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
            listener = try NWListener(using: parameters)
            listener.newConnectionHandler = { [weak self] connection in self?.accept(connection) }
            listener.start(queue: queue)
        }

        var port: UInt16? { listener.port.map(\.rawValue).flatMap { $0 == 0 ? nil : $0 } }
        var heads: [String] { lock.withLock { _heads } }
        func stop() { listener.cancel() }

        private func answer(_ head: String) -> String {
            let path = head.split(separator: " ").dropFirst().first.map(String.init) ?? ""
            switch path {
            case "/index.m3u8":
                let body = "#EXTM3U\n#EXT-X-TARGETDURATION:1\n#EXTINF:1.0,\nseg0.ts\n#EXTINF:1.0,\nseg1.ts\n#EXT-X-ENDLIST\n"
                return "HTTP/1.1 200 OK\r\nContent-Type: application/vnd.apple.mpegurl\r\nContent-Length: \(body.utf8.count)\r\nConnection: close\r\n\r\n\(body)"
            case "/seg0.ts":
                return "HTTP/1.1 302 Found\r\nLocation: http://127.0.0.1:\(redirectTarget)/elsewhere.ts\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"
            default:
                return "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"
            }
        }

        private func accept(_ connection: NWConnection) {
            connection.start(queue: queue)
            connection.receive(minimumIncompleteLength: 1, maximumLength: 16_384) { [weak self] data, _, _, _ in
                guard let self, let data, !data.isEmpty else {
                    connection.cancel()
                    return
                }
                let head = String(decoding: data, as: UTF8.self)
                self.lock.withLock { self._heads.append(head) }
                connection.send(content: Data(self.answer(head).utf8), completion: .contentProcessed { _ in
                    connection.cancel()
                })
            }
        }
    }

    nonisolated(unsafe) static var cores: [MPVHandle] = []

    private func wait(seconds: Double, until condition: () -> Bool) async {
        let deadline = Date().addingTimeInterval(seconds)
        while !condition(), Date() < deadline { try? await Task.sleep(for: .milliseconds(20)) }
    }

    /// Security S1. Without a forced demuxer, a failed lavf open made mpv fall back to its own playlist parser (measured
    /// 2026-12-05, mpv fada47d1, FFmpeg n9.1): its entries loaded as new files without the per-file options, so the
    /// segments were asked for again with no header, and a redirect was followed. `demuxer=lavf` with
    /// `demuxer-lavf-format=hls` ends the file instead: the token and every request stay on the playlist's origin.
    @Test func theTokenGoesToThePlaylistsOriginOnly() async throws {
        let other = try PathListener()
        let origin = try PathListener()
        defer { other.stop(); origin.stop() }
        await wait(seconds: 5) { other.port != nil && origin.port != nil }
        origin.redirectTarget = try #require(other.port)
        let port = try #require(origin.port)
        let ended = PlexProbeRedirectTests.Ended()
        let core = try MPVHandle(options: PlexProbeOptions.base() + [("vo", "null"), ("ao", "null"), ("audio", "no"),
                                                                       ("network-timeout", "3")],
                                 logLevel: PlexProbeOptions.logLevel, onEvent: { ended.record($0) })
        Self.cores.append(core)
        let options = try #require(PlexProbeTranscode.loadOptions(token: PlexProbeFixtures.token))
        core.command(["loadfile", "http://127.0.0.1:\(port)/index.m3u8", "replace", "-1", options])
        await wait(seconds: 10) { ended.ended }
        await wait(seconds: 1) { origin.heads.count >= 3 }
        core.command(["stop"])
        let header = "X-Plex-Token: \(PlexProbeFixtures.token)\r\n"
        func path(_ head: String) -> String { head.split(separator: " ").dropFirst().first.map(String.init) ?? "" }
        let tokened = origin.heads.filter { $0.contains(header) }.map(path)
        print("Transcode loopback: origin saw \(origin.heads.map(path)), \(tokened.count) with the token; other saw \(other.heads.count)")
        // The playlist and the segments went to the origin, every request with the header.
        #expect(tokened.first == "/index.m3u8")
        #expect(tokened.contains("/seg0.ts"))
        #expect(origin.heads.allSatisfy { $0.contains(header) }, "no request without the header (mpv's playlist fallback)")
        // The other host was never reached: the redirect wasn't followed, by FFmpeg or by a fallback.
        #expect(other.heads.isEmpty)
        // The per-file header was put back after the file.
        #expect(core.string("http-header-fields") == "")
    }
}
#endif
