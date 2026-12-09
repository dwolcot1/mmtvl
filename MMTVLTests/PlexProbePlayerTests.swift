#if MMTVL_DEV || DEBUG
import Foundation
import Network
import Testing
@testable import MMTVL

/// M17 L14–L16: the probe core's options and a part's per-file options.
struct PlexProbeOptionsTests {
    @Test func baseOptionsAreL14s() throws {
        let options = PlexProbeOptions.base()
        let names = options.map(\.name)
        #expect(options.last.map { "\($0.name)=\($0.value)" } == "video-timing-offset=0")
        #expect(Set(names).count == names.count, "an option set twice")
        func value(_ name: String) -> String? { options.first { $0.name == name }?.value }
        #expect(value("vo") == "libmpv")
        #expect(value("hwdec") == "videotoolbox")
        #expect(value("tls-verify") == "yes")
        #expect(value("tls-ca-file") == "/etc/ssl/cert.pem")
        #expect(value("audio-channels") == "7.1,5.1,stereo")
        #expect(value("demuxer-max-bytes") == "512MiB")
        #expect(value("demuxer-max-back-bytes") == "256MiB")
        #expect(value("sub-auto") == "no")
        #expect(value("blend-subtitles") == "no")
        // Step 4.1a: warnings, plus libmpv_render's verbose lines for the renderer it used.
        #expect(value("msg-level") == "all=warn,libmpv_render=v")
        #expect(PlexProbeOptions.logLevel == "terminal-default")
        #expect(value("video-sync") == "display-resample")
        #expect(value("idle") == "yes")
        for script in MPVOptions.scriptsOff { #expect(value(script.name) == script.value) }
        // Never (step 1.1's notes): network playlists can't open `env://` and other unsafe sources.
        #expect(value("load-unsafe-playlists") == nil)
        #expect(PlexProbeOptions.base(caFile: "/tmp/empty.pem").first { $0.name == "tls-ca-file" }?.value == "/tmp/empty.pem")
    }

    @Test func aPartLoadCarriesTheTokenOnlyAsThisFilesHeader() throws {
        let url = try #require(URL(string: "https://pms.example:32400/library/parts/100/1700000000/file.mkv"))
        let command = try #require(PlexProbeOptions.loadCommand(url: url, token: PlexProbeFixtures.token))
        #expect(command.prefix(4) == ["loadfile", url.absoluteString, "replace", "-1"])
        #expect(!command[1].contains(PlexProbeFixtures.token))
        let header = "X-Plex-Token: \(PlexProbeFixtures.token)"
        #expect(command[4] == "http-header-fields=%\(header.utf8.count)%\(header),stream-lavf-o=max_redirects=0,access-references=no")
        let from40 = try #require(PlexProbeOptions.loadOptions(token: PlexProbeFixtures.token, startPercent: 40))
        #expect(from40.hasSuffix(",start=40%"))
    }

    /// Security low 2: the token never goes to mpv for anything but https.
    @Test func onlyHTTPSPartsAreLoaded() throws {
        for text in ["http://pms.example:32400/library/parts/1/2/file.mkv", "ftp://pms.example/x",
                     "file:///tmp/x.mkv", "HTTPS://pms.example:32400/library/parts/1/2/file.mkv"] {
            let url = try #require(URL(string: text))
            let command = PlexProbeOptions.loadCommand(url: url, token: PlexProbeFixtures.token)
            #expect((command != nil) == text.lowercased().hasPrefix("https://"), "\(text)")
        }
    }

    /// Security low 1, info 6: the probe's switches come from the launch arguments only.
    @Test func launchSwitchesComeFromTheArgumentsOnly() {
        // Saved defaults (a persistent domain) aren't consulted.
        let defaults = UserDefaults(suiteName: "PlexProbeLaunchTests-\(UUID().uuidString)")!
        defaults.set(true, forKey: "plexProbe")
        defaults.set("/tmp/other.pem", forKey: "plexProbeCAFile")
        #expect(!PlexProbeLaunch.opensProbe(arguments: ["/Applications/MMTVL.app/Contents/MacOS/MMTVL"]))
        #expect(PlexProbeLaunch.caFile(arguments: ["MMTVL"]) == nil)
        #expect(PlexProbePlayer(caFile: PlexProbeLaunch.caFile(arguments: ["MMTVL"])).caFile == nil)
        // The arguments are.
        #expect(PlexProbeLaunch.opensProbe(arguments: ["MMTVL", "-windowed", "YES", "-plexProbe", "YES"]))
        #expect(!PlexProbeLaunch.opensProbe(arguments: ["MMTVL", "-plexProbe", "NO"]))
        #expect(!PlexProbeLaunch.opensProbe(arguments: ["MMTVL", "-plexProbe"]))
        #if DEBUG
        #expect(PlexProbeLaunch.caFile(arguments: ["MMTVL", "-plexProbeCAFile", "/tmp/empty.pem"]) == "/tmp/empty.pem")
        #else
        #expect(PlexProbeLaunch.caFile(arguments: ["MMTVL", "-plexProbeCAFile", "/tmp/empty.pem"]) == nil)
        #endif
        #expect(PlexProbeLaunch.caFile(arguments: ["MMTVL", "-plexProbeCAFile", ""]) == nil)
    }

    /// QA minor: after `forgetSecrets()` (the probe closed) mpv lines are dropped, not logged unredacted.
    @Test func linesAfterForgettingAreDropped() {
        let player = PlexProbePlayer(caFile: nil)
        #expect(player.loggedLine("[ffmpeg] http: fine") == "[ffmpeg] http: fine")
        player.forgetSecrets()
        #expect(player.loggedLine("[ffmpeg] http: \(PlexProbeFixtures.token)") == nil)
    }

    @Test func tokensMpvCantBeGivenAreRefused() {
        for bad in ["", "a,b", "a\r\nX-Evil: 1", "a b", "a%b", "a\"b", "a'b", "ä", String(repeating: "a", count: 4097)] {
            #expect(PlexProbeOptions.loadOptions(token: bad) == nil, "\(bad.debugDescription)")
        }
        for good in ["FAKEtoken1234567890", "abc.DEF+ghi/jkl=mn-o_p~q"] {
            #expect(PlexProbeOptions.loadOptions(token: good) != nil)
        }
    }
}

/// M17 step 2.2 (QA of step 2.1): neither the probe's requests nor mpv's load of a part follow a redirect, and the
/// token header reaches no other host. Loopback listeners only (`vo=null`, `ao=null`: nothing drawn or heard).
@Suite(.serialized)
struct PlexProbeRedirectTests {
    /// Records each request's head and answers it, then closes.
    nonisolated final class Listener: @unchecked Sendable {
        private let listener: NWListener
        private let lock = NSLock()
        private var _heads: [String] = []
        private let answer: @Sendable () -> String
        private let queue = DispatchQueue(label: "PlexProbeRedirectTests.listener")

        init(answer: @escaping @Sendable () -> String) throws {
            self.answer = answer
            let parameters = NWParameters.tcp
            parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
            listener = try NWListener(using: parameters)
            listener.newConnectionHandler = { [weak self] connection in self?.accept(connection) }
            listener.start(queue: queue)
        }

        var port: UInt16? { listener.port.map(\.rawValue).flatMap { $0 == 0 ? nil : $0 } }
        var heads: [String] { lock.withLock { _heads } }

        private func accept(_ connection: NWConnection) {
            connection.start(queue: queue)
            connection.receive(minimumIncompleteLength: 1, maximumLength: 16_384) { [weak self] data, _, _, _ in
                guard let self, let data, !data.isEmpty else {
                    connection.cancel()
                    return
                }
                let head = String(decoding: data, as: UTF8.self)
                self.lock.withLock { self._heads.append(head) }
                connection.send(content: Data(self.answer().utf8), completion: .contentProcessed { _ in
                    connection.cancel()
                })
            }
        }

        func stop() { listener.cancel() }
    }

    nonisolated enum Answer: Sendable {
        case redirect, hlsPlaylist, plainPlaylist

        func response(naming target: UInt16) -> String {
            let next = "http://127.0.0.1:\(target)/library/parts/2/1/next.mkv"
            switch self {
            case .redirect:
                return "HTTP/1.1 302 Found\r\nLocation: \(next)\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"
            case .hlsPlaylist:
                return Self.ok("application/vnd.apple.mpegurl",
                               "#EXTM3U\n#EXT-X-VERSION:3\n#EXT-X-TARGETDURATION:2\n#EXT-X-MEDIA-SEQUENCE:1\n#EXTINF:2.0,\n\(next)\n")
            case .plainPlaylist:
                return Self.ok("audio/x-mpegurl", "#EXTM3U\n#EXTINF:-1,Next\n\(next)\n")
            }
        }

        private static func ok(_ type: String, _ body: String) -> String {
            "HTTP/1.1 200 OK\r\nContent-Type: \(type)\r\nContent-Length: \(body.utf8.count)\r\nConnection: close\r\n\r\n\(body)"
        }
    }

    nonisolated final class Ended: @unchecked Sendable {
        private let lock = NSLock()
        private var _ended = false
        func record(_ event: MPVEvent) {
            if case .endFile(let reason, _) = event, reason == .eof || reason == .error {
                lock.withLock { _ended = true }
            }
        }
        var ended: Bool { lock.withLock { _ended } }
    }

    /// MPVHandle lives for the app's lifetime (its wakeup callback holds it unretained), so the test cores are kept.
    nonisolated(unsafe) static var cores: [MPVHandle] = []

    private func wait(seconds: Double, until condition: () -> Bool) async {
        let deadline = Date().addingTimeInterval(seconds)
        while !condition(), Date() < deadline { try? await Task.sleep(for: .milliseconds(20)) }
    }

    /// Two listeners: A answers with `answer` naming B; B answers 404.
    private func listeners(_ answer: Answer) async throws -> (first: Listener, second: Listener, url: URL) {
        let second = try Listener { "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n" }
        await wait(seconds: 5) { second.port != nil }
        let target = try #require(second.port)
        let first = try Listener { answer.response(naming: target) }
        await wait(seconds: 5) { first.port != nil }
        let port = try #require(first.port)
        let url = try #require(URL(string: "http://127.0.0.1:\(port)/library/parts/1/1/file.mkv"))
        return (first, second, url)
    }

    /// The probe's own options, made silent.
    private func core(_ ended: Ended) throws -> MPVHandle {
        let core = try MPVHandle(options: PlexProbeOptions.base() + [("vo", "null"), ("ao", "null"), ("audio", "no"),
                                                                       ("network-timeout", "3")],
                                 logLevel: PlexProbeOptions.logLevel, onEvent: { ended.record($0) })
        Self.cores.append(core)
        return core
    }

    @Test func theCoreTakesTheProbesOptions() throws {
        let core = try core(Ended())
        #expect(core.string("tls-verify") == "yes")
        #expect(core.string("tls-ca-file") == "/etc/ssl/cert.pem")
        #expect(core.string("audio-channels") == "7.1,5.1,stereo")
        #expect(core.string("sub-auto") == "no")
        #expect(core.string("blend-subtitles") == "no")
        // Defaults the per-file header relies on: a playlist's entries don't inherit it, and network playlists stay safe.
        #expect(core.string("playlist-inherit-options") == "no")
        #expect(core.string("load-unsafe-playlists") == "no")
        // Per-file only: nothing global.
        #expect(core.string("http-header-fields") == "")
    }

    @Test(arguments: [Answer.redirect, .hlsPlaylist, .plainPlaylist])
    func mpvSendsTheTokenToThePartsHostOnly(_ answer: Answer) async throws {
        let (first, second, url) = try await listeners(answer)
        defer { first.stop(); second.stop() }
        let ended = Ended()
        let core = try core(ended)
        // The listeners are plain http, which `loadCommand` refuses (security low 2): the same per-file options here.
        let options = try #require(PlexProbeOptions.loadOptions(token: PlexProbeFixtures.token))
        core.command(["loadfile", url.absoluteString, "replace", "-1", options])
        await wait(seconds: 10) { ended.ended || !second.heads.isEmpty }
        await wait(seconds: 1) { !second.heads.isEmpty }
        core.command(["stop"])
        // A got the header; the URL stayed bare.
        let head = try #require(first.heads.first)
        #expect(head.contains("X-Plex-Token: \(PlexProbeFixtures.token)\r\n"))
        #expect(!(head.split(separator: "\r\n").first ?? "").contains(PlexProbeFixtures.token))
        // B never sees the token; a redirect isn't followed at all.
        #expect(second.heads.allSatisfy { !$0.localizedCaseInsensitiveContains("x-plex-token") })
        if answer != .plainPlaylist { #expect(second.heads.isEmpty) }
        // The header was this file's only.
        #expect(core.string("http-header-fields") == "")
    }

    @Test func theProbesRequestsRefuseRedirects() async throws {
        let (first, second, url) = try await listeners(.redirect)
        defer { first.stop(); second.stop() }
        var request = URLRequest(url: url)
        request.setValue(PlexProbeFixtures.token, forHTTPHeaderField: "X-Plex-Token")
        let (_, status) = try await PlexProbeNetwork.make().send(request)
        #expect(status == 302)
        #expect(first.heads.count == 1)
        #expect(second.heads.isEmpty)
    }

    /// The control: URLSession's default follows A to B with the custom header, which is why the probe refuses.
    @Test func aDefaultSessionWouldCarryTheTokenOn() async throws {
        let (first, second, url) = try await listeners(.redirect)
        defer { first.stop(); second.stop() }
        var request = URLRequest(url: url)
        request.setValue(PlexProbeFixtures.token, forHTTPHeaderField: "X-Plex-Token")
        let session = URLSession(configuration: .ephemeral)
        _ = try? await session.data(for: request)
        #expect(second.heads.contains { $0.contains(PlexProbeFixtures.token) })
    }
}
#endif
