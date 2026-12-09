#if MMTVL_DEV || DEBUG
import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import MMTVL

/// M17 step 4.1a: the decision variants, the decision check (stub transport, `.example` hosts, a fake token), the
/// record's new fields, the transcode fixes, the renderer line and the forced full decode. Step 4.1b: the decision
/// codes (a 2xx isn't a success), the HLS target variants and their encoding, no `start.m3u8` without a conversion.
struct PlexProbeDecisionCheckTests {
    private typealias F = PlexProbeFixtures
    private typealias V = PlexProbeDecisionVariant
    private typealias C = PlexProbeDecisionCheck
    static let session = "0123456789abcdef0123456789abcdef"

    // MARK: Variants

    private func direct(_ variant: V = .baseline) -> URLRequest {
        PlexProbeAPI.decisionRequest(server: F.server, token: F.token, F.client, ratingKey: "101", mediaIndex: 0,
                                     partIndex: 0, variant: variant)!
    }

    private func transcode(_ variant: V = .baseline, start: Bool = false) -> URLRequest {
        start
            ? PlexProbeTranscode.startRequest(server: F.server, token: F.token, F.client, .video1080p8M, ratingKey: "101",
                                              mediaIndex: 0, container: "mkv", session: Self.session, variant: variant)!
            : PlexProbeTranscode.decisionRequest(server: F.server, token: F.token, F.client, .video1080p8M,
                                                 ratingKey: "101", mediaIndex: 0, container: "mkv",
                                                 session: Self.session, variant: variant)!
    }

    private func query(_ request: URLRequest) -> [String] {
        (request.url?.query(percentEncoded: true) ?? "").split(separator: "&").map(String.init)
    }

    /// Query fields and headers that differ from `base`'s, as "name=value" (gone: "-name").
    private func changes(_ request: URLRequest, from base: URLRequest) -> Set<String> {
        let mine = Set(query(request)), theirs = Set(query(base))
        var result = mine.subtracting(theirs).map { "q:\($0)" } + theirs.subtracting(mine).map { "q-:\($0)" }
        let headers = request.allHTTPHeaderFields ?? [:], baseHeaders = base.allHTTPHeaderFields ?? [:]
        for name in Set(headers.keys).union(baseHeaders.keys) where headers[name] != baseHeaders[name] {
            result.append("h:\(name)=\(headers[name] ?? "-")")
        }
        return Set(result)
    }

    @Test func theBaselineIsTheRequestAsBefore() {
        // Byte for byte what the probe sent before step 4.1a.
        let request = direct()
        #expect(request.url?.absoluteString == "https://pms.example:32400/video/:/transcode/universal/decision"
                + "?path=/library/metadata/101&mediaIndex=0&partIndex=0&directPlay=1&directStream=1&protocol=http&subtitles=none")
        #expect(request.allHTTPHeaderFields == PlexAPI.headers(F.client, token: F.token))
        let defaulted = PlexProbeAPI.decisionRequest(server: F.server, token: F.token, F.client, ratingKey: "101",
                                                     mediaIndex: 0, partIndex: 0)!
        #expect(defaulted == request)
        #expect(transcode().url?.absoluteString == "https://pms.example:32400/video/:/transcode/universal/decision"
                + "?path=/library/metadata/101&mediaIndex=0&partIndex=0&protocol=hls&fastSeek=1&location=lan&subtitles=none"
                + "&session=\(Self.session)&directPlay=0&directStream=1&directStreamAudio=1&videoResolution=1920x1080"
                + "&maxVideoBitrate=8000&videoQuality=99")
        var expectedHeaders = PlexAPI.headers(F.client, token: F.token)
        expectedHeaders["X-Plex-Session-Identifier"] = Self.session
        expectedHeaders["X-Plex-Client-Profile-Extra"] = PlexProbeTranscode.profileExtra(.video1080p8M, container: "mkv")
            .joined(separator: "+")
        #expect(transcode().allHTTPHeaderFields == expectedHeaders)
        let stop = PlexProbeTranscode.stopRequest(server: F.server, token: F.token, F.client, session: Self.session)!
        #expect(stop.allHTTPHeaderFields?["X-Plex-Platform"] == "macOS")
        #expect(V.baseline.name == "baseline")
    }

    @Test func eachVariantChangesExactlyItsItem() {
        let encodedPath = "path=%2Flibrary%2Fmetadata%2F101"
        let expected: [V.Tweak: (direct: Set<String>, transcode: Set<String>)] = [
            .clientProfileGeneric: (["h:X-Plex-Client-Profile-Name=Generic"], ["h:X-Plex-Client-Profile-Name=Generic"]),
            .platformChrome: (["h:X-Plex-Platform=Chrome"], ["h:X-Plex-Platform=Chrome"]),
            .asciiDeviceName: (["h:X-Plex-Device-Name=Mac"], ["h:X-Plex-Device-Name=Mac"]),
            .subtitlesAuto: (["q:subtitles=auto", "q-:subtitles=none"], ["q:subtitles=burn", "q-:subtitles=none"]),
            .mde: (["q:hasMDE=1", "q:mediaBufferSize=50000"], ["q:hasMDE=1", "q:mediaBufferSize=50000"]),
            .encodedPath: (["q:\(encodedPath)", "q-:path=/library/metadata/101"],
                           ["q:\(encodedPath)", "q-:path=/library/metadata/101"]),
            // Step 4.1b: the extra moves from the header into the query, the HLS target first.
            .hlsTarget: (["q:X-Plex-Client-Profile-Extra=\(Self.encoded([V.hlsTargetDirective(), V.directPlayDirective]))"],
                         ["q:X-Plex-Client-Profile-Extra=\(Self.encoded([V.hlsTargetDirective()] + PlexProbeTranscode.profileExtra(.video1080p8M, container: "mkv")))",
                          "h:X-Plex-Client-Profile-Extra=-"]),
        ]
        for tweak in V.Tweak.allCases {
            let variant = V([tweak])
            #expect(variant.name == tweak.rawValue)
            #expect(changes(direct(variant), from: direct()) == expected[tweak]?.direct, "direct \(tweak)")
            #expect(changes(transcode(variant), from: transcode()) == expected[tweak]?.transcode, "transcode \(tweak)")
            // start.m3u8 asks what the decision asked.
            #expect(transcode(variant, start: true).url?.query() == transcode(variant).url?.query())
        }
        // All together: the union.
        let all = changes(direct(.combined), from: direct())
        #expect(all == expected.values.reduce(into: Set<String>()) { $0.formUnion($1.direct) })
        #expect(V.combined.name == "all")
        // The server still reads the same path from the encoded form.
        let items = URLComponents(url: direct(V([.encodedPath])).url!, resolvingAgainstBaseURL: false)?.queryItems
        #expect(items?.first { $0.name == "path" }?.value == "/library/metadata/101")
        // The token stays out of every URL.
        for variant in V.checkOrder { #expect(!(direct(variant).url?.absoluteString.contains(F.token) ?? true)) }
    }

    @Test func headerTweaksFollowTheSessionsOtherRequests() {
        let variant = V([.platformChrome, .clientProfileGeneric])
        let stop = PlexProbeTranscode.stopRequest(server: F.server, token: F.token, F.client, session: Self.session,
                                                  variant: variant)!
        let playlist = PlexProbeTranscode.playlistRequest(F.server.appending(path: "x.m3u8"), token: F.token, F.client,
                                                          variant: variant)
        for request in [stop, playlist] {
            #expect(request.value(forHTTPHeaderField: "X-Plex-Platform") == "Chrome")
            #expect(request.value(forHTTPHeaderField: "X-Plex-Client-Profile-Name") == "Generic")
        }
        #expect(stop.url?.query() == "session=\(Self.session)")
    }

    /// The extra joined with `+`, then percent-encoded as `encodeURIComponent` does.
    static func encoded(_ extra: [String]) -> String {
        extra.joined(separator: "+").addingPercentEncoding(withAllowedCharacters: V.uriComponentAllowed)!
    }

    @Test func theCheckOrder() {
        // Step 4.1b: the HLS target with the two identities the server accepted first, then 4.1a's table.
        #expect(V.checkOrder.map(\.name) == ["client-profile-generic+hls-target", "platform-chrome+hls-target",
                                             "baseline", "client-profile-generic", "platform-chrome",
                                             "ascii-device-name", "subtitles-auto", "has-mde", "encoded-path", "all"])
        #expect(V.combined.has(.hlsTarget))
    }

    // MARK: The HLS target (step 4.1b)

    @Test func theProfileExtrasExactEncodingOnTheDecisionAndStart() throws {
        let variant = V([.platformChrome, .hlsTarget])
        func request(_ start: Bool) -> URLRequest {
            start
                ? PlexProbeTranscode.startRequest(server: F.server, token: F.token, F.client, .audio6chAC3, ratingKey: "101",
                                                  mediaIndex: 0, container: "mkv", session: Self.session, variant: variant)!
                : PlexProbeTranscode.decisionRequest(server: F.server, token: F.token, F.client, .audio6chAC3,
                                                     ratingKey: "101", mediaIndex: 0, container: "mkv",
                                                     session: Self.session, variant: variant)!
        }
        // Pinned by hand: `&`, `=`, `+` and `,` percent-encoded; `(`, `)`, `*`, `-`, `.` as they are.
        let expected = "X-Plex-Client-Profile-Extra="
            + "add-transcode-target(type%3DvideoProfile%26context%3Dstreaming%26protocol%3Dhls%26container%3Dmpegts"
            + "%26videoCodec%3Dh264%26audioCodec%3Dac3%26replace%3Dtrue)"
            + "%2Badd-transcode-target-codec(type%3DvideoProfile%26context%3Dstreaming%26protocol%3Dhls"
            + "%26videoCodec%3Dh264%26audioCodec%3Dac3)"
            + "%2Badd-limitation(scope%3DvideoAudioCodec%26scopeName%3D*%26type%3DupperBound%26name%3Daudio.channels"
            + "%26value%3D6%26isRequired%3Dtrue)"
        for start in [false, true] {
            let made = request(start)
            #expect(query(made).last == expected, "start \(start)")
            #expect(made.value(forHTTPHeaderField: "X-Plex-Client-Profile-Extra") == nil)
            #expect(made.value(forHTTPHeaderField: "X-Plex-Platform") == "Chrome")
            // The server reads back exactly the directives, `+` and all.
            let items = URLComponents(url: made.url!, resolvingAgainstBaseURL: false)?.queryItems
            #expect(items?.first { $0.name == "X-Plex-Client-Profile-Extra" }?.value
                    == ([V.hlsTargetDirective(audioCodecs: ["ac3"])]
                        + PlexProbeTranscode.profileExtra(.audio6chAC3, container: "mkv")).joined(separator: "+"))
            #expect(!(made.url?.absoluteString.contains(F.token) ?? true))
        }
        // start.m3u8 asks exactly what the decision asked.
        #expect(request(true).url?.query(percentEncoded: true) == request(false).url?.query(percentEncoded: true))
        // The session's other requests carry the identity, not the extra.
        let stop = PlexProbeTranscode.stopRequest(server: F.server, token: F.token, F.client, session: Self.session,
                                                  variant: variant)!
        #expect(stop.url?.query() == "session=\(Self.session)")
        #expect(stop.value(forHTTPHeaderField: "X-Plex-Client-Profile-Extra") == nil)
    }

    @Test func theAC3RowsTargetAsksForAC3Only() {
        #expect(PlexProbeTranscode.hlsAudioCodecs(.audio6chAC3) == ["ac3"])
        #expect(PlexProbeTranscode.hlsAudioCodecs(.video1080p8M) == ["aac", "ac3", "eac3"])
        let target = V.hlsTargetDirective(audioCodecs: ["ac3"])
        #expect(target == "add-transcode-target(type=videoProfile&context=streaming&protocol=hls&container=mpegts"
                + "&videoCodec=h264&audioCodec=ac3&replace=true)")
        // The 4.1a directive names the same video and audio codec.
        let codec = PlexProbeTranscode.profileExtra(.audio6chAC3, container: "mkv")[0]
        #expect(codec.contains("videoCodec=h264&audioCodec=ac3"))
        #expect(V.hlsTargetDirective() .contains("audioCodec=aac,ac3,eac3&"))
    }

    @Test func theDecisionCodes() {
        // The user's run: 200, general 2000, transcode 4005, direct play 3000.
        #expect(!C.canTranscode(general: 2000, transcode: 4005))
        #expect(!C.canTranscode(general: 1001, transcode: 4005))
        #expect(!C.canTranscode(general: 2000, transcode: 1001))
        #expect(!C.canTranscode(general: 1000, transcode: nil))
        #expect(!C.canTranscode(general: nil, transcode: nil))
        #expect(C.canTranscode(general: 1001, transcode: 1001))
        #expect(C.canTranscode(general: nil, transcode: 1001))
        #expect(C.canTranscode(general: 1001, transcode: nil))
        // A row is a success only as a 2xx with those codes.
        #expect(C.Row(variant: "x", status: 200, generalCode: 1001, transcodeCode: 1001, directPlayCode: 3000).canTranscode)
        #expect(!C.Row(variant: "x", status: 200, generalCode: 2000, transcodeCode: 4005, directPlayCode: 3000).canTranscode)
        #expect(!C.Row(variant: "x", status: 400, generalCode: 1001, transcodeCode: 1001).canTranscode)
        #expect(!C.Row(variant: "x", status: 200).canTranscode)
        // The table's text: numbers only, ✓ only for a real "can transcode".
        #expect(PlexProbeView.rowText(C.Row(variant: "x", status: 200, generalCode: 2000, transcodeCode: 4005,
                                            directPlayCode: 3000)) == "200 · 2000 · 4005 · 3000")
        #expect(PlexProbeView.rowText(C.Row(variant: "x", status: 200, generalCode: 1001, transcodeCode: 1001,
                                            directPlayCode: 3000)) == "200 · 1001 · 1001 · 3000 ✓")
        #expect(PlexProbeView.rowText(C.Row(variant: "x", status: 200)) == "200")
        #expect(PlexProbeView.rowText(C.Row(variant: "x", status: 400)) == "400")
        #expect(PlexProbeView.rowText(C.Row(variant: "x", status: 0)) == "no answer")
    }

    // MARK: The check

    /// Answers 200 only to requests `accepts` likes, else `refusal`; records every request. Step 4.1b: a 200 to a
    /// direct decision (`directPlay=1`) is "Direct play OK."; to a transcode decision, "Conversion OK." when
    /// `converts` likes it, else the user's "no conversion profile" answer (2000 / 4005 / 3000).
    nonisolated final class Stub: @unchecked Sendable {
        private let lock = NSLock()
        private var log: [URLRequest] = []
        let accepts: @Sendable (URLRequest) -> Bool
        let converts: @Sendable (URLRequest) -> Bool
        let refusal: Int
        let body: String
        /// Called before each answer with the request's index (0 first).
        var onSend: (@Sendable (Int) async -> Void)?

        init(refusal: Int = 400, body: String = "<html><body>Bad Request</body></html>",
             converts: @escaping @Sendable (URLRequest) -> Bool = { _ in true },
             accepts: @escaping @Sendable (URLRequest) -> Bool) {
            self.accepts = accepts
            self.converts = converts
            self.refusal = refusal
            self.body = body
        }

        private var _holding = false
        private var _failFirst = 0

        var requests: [URLRequest] { lock.withLock { log } }
        /// While true, a request waits (30 s, or until its task is cancelled).
        var holding: Bool {
            get { lock.withLock { _holding } }
            set { lock.withLock { _holding = newValue } }
        }
        /// This many requests (from now) throw instead of answering: no answer, status 0. `Int.max`: all.
        var failFirst: Int {
            get { lock.withLock { _failFirst } }
            set { lock.withLock { _failFirst = newValue } }
        }

        func send(_ request: URLRequest) async throws -> (Data, Int) {
            let (fails, index) = lock.withLock { () -> (Bool, Int) in
                log.append(request)
                guard _failFirst > 0 else { return (false, log.count - 1) }
                if _failFirst != Int.max { _failFirst -= 1 }
                return (true, log.count - 1)
            }
            if let onSend { await onSend(index) }
            if holding { try await Task.sleep(for: .seconds(30)) }
            if fails { throw URLError(.timedOut) }
            guard accepts(request) else { return (Data(body.utf8), refusal) }
            if request.url?.query()?.contains("directPlay=1") == true { return (Data(Self.decisionJSON.utf8), 200) }
            return (Data((converts(request) ? Self.convertsJSON : Self.noConversionJSON).utf8), 200)
        }

        static let decisionJSON = """
            {"MediaContainer":{"generalDecisionCode":1000,"generalDecisionText":"Direct play OK.",
              "directPlayDecisionCode":1000,"Metadata":[{"Media":[{"Part":[{"decision":"directplay"}]}]}]}}
            """
        static let convertsJSON = """
            {"MediaContainer":{"generalDecisionCode":1001,"generalDecisionText":"Direct play not available; Conversion OK.",
              "directPlayDecisionCode":3000,"directPlayDecisionText":"App cannot direct play this item. Direct play is disabled.",
              "transcodeDecisionCode":1001,"transcodeDecisionText":"Direct play not available; Conversion OK.",
              "Metadata":[{"Media":[{"Part":[{"decision":"transcode","Stream":[{"streamType":1,"codec":"h264","decision":"transcode"}]}]}]}]}}
            """
        /// The user's run, 2026-12-09 (texts as the server sent them; no title in them).
        static let noConversionJSON = """
            {"MediaContainer":{"generalDecisionCode":2000,"generalDecisionText":"Neither direct play nor conversion is available.",
              "directPlayDecisionCode":3000,"directPlayDecisionText":"App cannot direct play this item. Direct play is disabled.",
              "transcodeDecisionCode":4005,"transcodeDecisionText":"Cannot convert this item. No conversion profile found for protocol hls."}}
            """
    }

    private func run(_ mode: C.Mode, _ stub: Stub) async throws -> (C.Outcome, [String]) {
        var lines: [String] = []
        let outcome = try await C.run(mode: mode, date: Date(timeIntervalSince1970: 1_796_000_000),
                                      send: { variant in try await stub.send(self.transcode(variant)) },
                                      log: { lines.append($0) })
        return (outcome, lines)
    }

    private static let chrome: @Sendable (URLRequest) -> Bool = { $0.value(forHTTPHeaderField: "X-Plex-Platform") == "Chrome" }
    private static let generic: @Sendable (URLRequest) -> Bool = {
        $0.value(forHTTPHeaderField: "X-Plex-Client-Profile-Name") == "Generic"
    }
    /// The HLS target is in the request.
    private static let hls: @Sendable (URLRequest) -> Bool = {
        $0.url?.query()?.contains("X-Plex-Client-Profile-Extra=add-transcode-target(") == true
    }

    @Test func theCheckStopsAtTheFirstThatCanTranscode() async throws {
        let stub = Stub(accepts: Self.chrome)
        let (outcome, lines) = try await run(.firstSuccess, stub)
        #expect(stub.requests.count == 2)
        #expect(outcome.report.rows == [C.Row(variant: "client-profile-generic+hls-target", status: 400),
                                        C.Row(variant: "platform-chrome+hls-target", status: 200, generalCode: 1001,
                                              transcodeCode: 1001, directPlayCode: 3000)])
        #expect(outcome.winner == V([.platformChrome, .hlsTarget]))
        #expect(outcome.accepted == V([.platformChrome, .hlsTarget]))
        #expect(outcome.report.winner == "platform-chrome+hls-target")
        #expect(lines.contains("Probe: decision check client-profile-generic+hls-target: 400"))
        #expect(lines.contains("Probe: decision check platform-chrome+hls-target: 200, general 1001, transcode 1001, "
                               + "direct play 3000, can transcode"))
        #expect(lines.last == "Probe: transcodes use platform-chrome+hls-target")
        // Every check request is the transcode decision: no start.m3u8, directPlay=0, protocol hls.
        #expect(stub.requests.allSatisfy { $0.url?.path().hasSuffix("/transcode/universal/decision") == true })
        #expect(stub.requests.allSatisfy { $0.url?.query()?.contains("directPlay=0&") == true })
    }

    /// Step 4.1b: a 200 that says "no conversion" isn't a success; the check goes on to the variant that converts.
    @Test func aTwoHundredWithoutAConversionIsNotASuccess() async throws {
        // Variant 1 refused, variant 2 answers 2000 / 4005, variant 3 (the baseline here) converts.
        let generic = Self.generic
        let stub = Stub(converts: { $0.value(forHTTPHeaderField: "X-Plex-Platform") != "Chrome" }) { !generic($0) }
        let (outcome, lines) = try await run(.firstSuccess, stub)
        #expect(stub.requests.count == 3)
        #expect(outcome.report.rows.map(\.status) == [400, 200, 200])
        #expect(outcome.report.rows[1] == C.Row(variant: "platform-chrome+hls-target", status: 200, generalCode: 2000,
                                                transcodeCode: 4005, directPlayCode: 3000))
        #expect(!outcome.report.rows[1].canTranscode)
        #expect(outcome.winner == .baseline)
        #expect(outcome.accepted == V([.platformChrome, .hlsTarget]))
        #expect(outcome.report.accepted == "platform-chrome+hls-target")
        #expect(lines.contains("Probe: decision check platform-chrome+hls-target: 200, general 2000, transcode 4005, "
                               + "direct play 3000"))
    }

    @Test func theFullTableAsksEveryVariant() async throws {
        let stub = Stub(converts: Self.hls, accepts: Self.chrome)
        let (outcome, _) = try await run(.all, stub)
        #expect(stub.requests.count == 10)
        #expect(outcome.report.rows.map(\.variant) == V.checkOrder.map(\.name))
        #expect(outcome.report.rows.map(\.status) == [400, 200, 400, 400, 200, 400, 400, 400, 400, 200])
        #expect(outcome.report.rows.map(\.canTranscode)
                == [false, true, false, false, false, false, false, false, false, true])
        // Chrome without the target: 200, no conversion (the user's run).
        #expect(outcome.report.rows[4].transcodeCode == 4005)
        // The winner is the first in the order.
        #expect(outcome.winner == V([.platformChrome, .hlsTarget]))
    }

    @Test func nothingWorks() async throws {
        let stub = Stub { _ in false }
        let (outcome, lines) = try await run(.firstSuccess, stub)
        #expect(stub.requests.count == 10)
        #expect(outcome.winner == nil)
        #expect(outcome.accepted == nil)
        #expect(outcome.report.winner == nil)
        #expect(lines.last == "Probe: decision check: no variant can transcode; decisions use baseline")
        #expect(lines.filter { $0.contains(" body: ") }.count == 10)
        #expect(lines.contains("Probe: decision check baseline body: \(stub.body.utf8.count) bytes, html, root html"))
    }

    /// Step 4.1b: every 2xx without a conversion: all are asked, none wins, the first 2xx is kept for direct decisions.
    @Test func noConversionAnywhere() async throws {
        let stub = Stub(converts: { _ in false }) { _ in true }
        let (outcome, lines) = try await run(.firstSuccess, stub)
        #expect(stub.requests.count == 10)
        #expect(outcome.winner == nil)
        #expect(outcome.accepted == V([.clientProfileGeneric, .hlsTarget]))
        #expect(outcome.report.rows.allSatisfy { $0.generalCode == 2000 && $0.transcodeCode == 4005 })
        #expect(lines.last == "Probe: decision check: no variant can transcode; decisions use client-profile-generic+hls-target")
        // No text from the answers in a line: names, numbers and fixed words.
        for line in lines {
            for word in ["Neither", "convert", "profile found", "disabled", "Conversion"] {
                #expect(!line.contains(word), "\(word) in \(line)")
            }
        }
    }

    /// QA Q4: a variant with no answer is a 0 row, and the check goes on.
    @Test func aVariantWithNoAnswerIsAZeroRow() async throws {
        let stub = Stub { _ in true }
        stub.failFirst = 1
        let (outcome, lines) = try await run(.firstSuccess, stub)
        #expect(outcome.report.rows.map(\.status) == [0, 200])
        #expect(outcome.report.rows[0] == C.Row(variant: "client-profile-generic+hls-target", status: 0))
        #expect(outcome.winner == V([.platformChrome, .hlsTarget]))
        // No body line for a variant that got no answer.
        #expect(!lines.contains { $0.hasPrefix("Probe: decision check client-profile-generic+hls-target body") })
    }

    @Test func aRefusedTokenStopsTheCheck() async throws {
        let stub = Stub(refusal: 401) { _ in false }
        let (outcome, _) = try await run(.all, stub)
        #expect(stub.requests.count == 1)
        #expect(outcome.unauthorized)
    }

    @Test func theTableFileHoldsNamesAndCodesOnly() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "PlexProbeDecisionCheckTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "probe").appending(path: C.fileName)
        let report = C.Report(date: Date(timeIntervalSince1970: 1_796_000_000), mode: .all,
                              rows: [C.Row(variant: "baseline", status: 400),
                                     C.Row(variant: "platform-chrome", status: 200, generalCode: 2000, transcodeCode: 4005,
                                           directPlayCode: 3000),
                                     C.Row(variant: "platform-chrome+hls-target", status: 200, generalCode: 1001,
                                           transcodeCode: 1001, directPlayCode: 3000)],
                              winner: "platform-chrome+hls-target", accepted: "platform-chrome")
        try C.save(report, to: url)
        #expect(C.read(from: url) == report)
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        #expect((attributes[.posixPermissions] as? Int) == 0o600)
        let text = String(decoding: try Data(contentsOf: url), as: UTF8.self)
        #expect(!text.contains("example") && !text.contains(F.token))
        // Step 4.1b: the codes, as numbers, and the version.
        #expect(text.contains(#""transcodeCode" : 4005"#))
        #expect(text.contains(#""version" : 2"#))
    }

    // MARK: The body summary (security review M1)

    /// The summary's whole vocabulary: digits and these fixed words.
    private func isFixedVocabulary(_ text: String) -> Bool {
        let allowed: Set<String> = ["bytes", "empty", "json", "html", "xml", "other", "root", "Response", "MediaContainer"]
        return text.split(whereSeparator: { $0 == " " || $0 == "," }).allSatisfy {
            allowed.contains(String($0)) || $0.allSatisfy(\.isNumber)
        }
    }

    @Test func theBodySummaryCarriesNoTextFromTheBody() {
        let uuid = "3F2504E0-4F89-11D3-9A0C-0305E82C3301"
        let secrets = [F.token, F.host, "nas.local", "someone@mail.example", "The Quiet Harbour", "Quiet",
                       "The.Matrix.1999.1080p.BluRay-GRP.mkv", "Matrix", "BluRay", "/library/metadata/123", "123", uuid,
                       "4F89", "Bad Request"]
        let bodies = [
            """
            <html><head><title>Bad Request</title></head><body><h1>400 Bad Request</h1>
            <p>/library/metadata/123 from pms.example and nas.local, token=\(F.token), someone@mail.example,
            The Quiet Harbour, file The.Matrix.1999.1080p.BluRay-GRP.mkv, id \(uuid)</p></body></html>
            """,
            """
            <?xml version="1.0" encoding="UTF-8"?>
            <!DOCTYPE x><Response code="400" status="The Quiet Harbour \(uuid) someone@mail.example"/>
            """,
            #"<MediaContainer size="0" title="The.Matrix.1999.1080p.BluRay-GRP.mkv" host="nas.local"/>"#,
            #"<The.Matrix.1999.1080p.BluRay-GRP.mkv/>"#,
            #"{"error":"The Quiet Harbour \#(uuid) \#(F.token)"}"#,
            "The Quiet Harbour someone@mail.example nas.local \(F.token)",
            "",
        ]
        var summaries: [String] = []
        for body in bodies {
            let summary = C.bodySummary(Data(body.utf8))
            summaries.append(summary)
            #expect(isFixedVocabulary(summary), "\(summary)")
            for secret in secrets { #expect(!summary.contains(secret), "\(secret) in \(summary)") }
        }
        #expect(summaries[0] == "\(bodies[0].utf8.count) bytes, html, root html")
        #expect(summaries[1].hasSuffix(", xml, root Response"))
        #expect(summaries[2].hasSuffix(", xml, root MediaContainer"))
        #expect(summaries[3].hasSuffix(", xml, root other"))
        #expect(summaries[4].hasSuffix(", json"))
        #expect(summaries[5].hasSuffix(", other"))
        #expect(summaries[6] == "0 bytes, empty")
    }

    /// The same through the check's log lines: every line is a name, a status and the summary.
    @Test func theChecksLogLinesCarryNoBodyText() async throws {
        let body = "<Response status=\"The Quiet Harbour nas.local someone@mail.example \(F.token)\"/>"
        let stub = Stub(body: body) { _ in false }
        let (_, lines) = try await run(.all, stub)
        for line in lines {
            for secret in [F.token, "Quiet", "nas.local", "someone", "mail.example"] {
                #expect(!line.contains(secret), "\(secret) in \(line)")
            }
        }
        #expect(lines.contains("Probe: decision check all body: \(body.utf8.count) bytes, xml, root Response"))
    }

    // MARK: The model

    /// A server whose decision answers 200 only to `accepts`, else 400; the rest is the fixtures' fake server.
    private func makeModel(converts: @escaping @Sendable (URLRequest) -> Bool = { _ in true },
                           accepts: @escaping @Sendable (URLRequest) -> Bool)
        -> (PlexProbeModel, Stub, StubProbePlayer, PlexProbeControlsTests.Saved, ReportBox) {
        let (model, stub, player, saved, reports, _) = makeModelAndServer(converts: converts, accepts: accepts)
        return (model, stub, player, saved, reports)
    }

    private static let startKey = "GET \(PlexProbeFixtures.host)/video/:/transcode/universal/start.m3u8"

    private func makeModelAndServer(converts: @escaping @Sendable (URLRequest) -> Bool = { _ in true },
                                    makeSessionID: @escaping () -> String = { Self.session },
                                    accepts: @escaping @Sendable (URLRequest) -> Bool)
        -> (PlexProbeModel, Stub, StubProbePlayer, PlexProbeControlsTests.Saved, ReportBox, FakePlexServer) {
        let fake = F.fakeServer()
        let stub = Stub(converts: converts, accepts: accepts)
        fake.on("GET \(F.host)/video/:/transcode/universal/start.m3u8") { _ in (Data("x".utf8), 500) }
        fake.on("GET \(F.host)/video/:/transcode/universal/stop", json: "{}")
        let network = PlexNetwork { request in
            if request.url?.path().hasSuffix("/decision") == true { return try await stub.send(request) }
            return try await fake.network.send(request)
        }
        let player = StubProbePlayer()
        let saved = PlexProbeControlsTests.Saved()
        let reports = ReportBox()
        let model = PlexProbeModel(environment: PlexProbeModel.Environment(
            server: { (F.server, F.token) }, client: F.client, network: network, makePlayer: { player },
            saveRecord: { saved.records.append($0) }, statsInterval: .seconds(3600),
            sleep: { _ in }, makeSessionID: makeSessionID, saveDecisionCheck: { reports.reports.append($0) }))
        return (model, stub, player, saved, reports, fake)
    }

    final class ReportBox { var reports: [PlexProbeDecisionCheck.Report] = [] }

    /// QA Q2: a check where nothing answered isn't done; the next playback checks again.
    @Test func aCheckWithNoAnswersRunsAgain() async {
        let (model, stub, player, saved, reports) = makeModel { _ in true }
        stub.failFirst = Int.max
        await playFirst(model)
        // The check (10, unanswered), then the direct decision (the baseline, unanswered).
        #expect(stub.requests.count == 11)
        #expect(!model.decisionChecked)
        #expect(model.decisionVariant == .baseline)
        // Playback still goes on, and the record says there was no answer.
        #expect(player.plays.count == 1)
        #expect(model.record?.decisionStatus == 0)
        #expect(reports.reports.first?.rows.allSatisfy { $0.status == 0 } == true)
        // The next playback runs a new check, which now succeeds at once.
        stub.failFirst = 0
        _ = model.handle(.back)
        _ = model.handle(.select)
        await model.playTask?.value
        #expect(stub.requests.count == 13)
        #expect(model.decisionChecked)
        #expect(saved.records.first?.decisionStatus == 0)
    }

    /// QA Q3: a transcode decision with no check done (the direct one got no answers) runs the check first.
    @Test func aTranscodeWithoutACheckRunsItFirst() async throws {
        let (model, stub, player, _, _) = makeModel {
            $0.value(forHTTPHeaderField: "X-Plex-Client-Profile-Name") == "Generic"
        }
        stub.failFirst = Int.max
        await playFirst(model)
        #expect(!model.decisionChecked)
        stub.failFirst = 0
        player.onEvent?(.playing(milliseconds: 5))
        _ = model.handle(.menu)
        let target = try #require(model.menuItems.firstIndex(of: .transcode(.audio6chAC3)))
        for _ in 0..<target { _ = model.handle(.down) }
        _ = model.handle(.select)
        await model.playTask?.value
        // 10 + 1 unanswered, then the check (generic + HLS target converts at once), then the transcode decision with
        // the winner.
        #expect(stub.requests.count == 13)
        #expect(model.decisionChecked)
        #expect(model.decisionVariant == V([.clientProfileGeneric, .hlsTarget]))
        let last = try #require(stub.requests.last)
        #expect(last.value(forHTTPHeaderField: "X-Plex-Session-Identifier") == Self.session)
        #expect(last.value(forHTTPHeaderField: "X-Plex-Client-Profile-Name") == "Generic")
        #expect(Self.hls(last))
    }

    /// QA Q4: Back during the tools menu's check: no winner, no file, and it runs again next time.
    @Test func backStopsTheToolsCheckAndItRunsAgain() async throws {
        let (model, stub, _, _, reports) = makeModel(accepts: Self.chrome)
        stub.holding = true
        model.open()
        await model.loadTask?.value
        _ = model.handle(.menu)
        let index = try #require(model.tools.firstIndex(of: .decisionCheck))
        for _ in 0..<index { _ = model.handle(.down) }
        _ = model.handle(.select)
        let task = try #require(model.decisionCheckTask)
        #expect(model.handle(.back) == .handled)
        #expect(!model.isRunningDecisionCheck)
        #expect(model.notice == "Decision Check stopped.")
        await task.value
        #expect(model.decisionVariant == .baseline)
        #expect(!model.decisionChecked)
        #expect(model.decisionCheckRows == nil)
        #expect(reports.reports.isEmpty)
        // Again, unheld: the whole table.
        stub.holding = false
        _ = model.handle(.menu)
        for _ in 0..<index { _ = model.handle(.down) }
        _ = model.handle(.select)
        await model.decisionCheckTask?.value
        #expect(model.decisionCheckRows?.count == 10)
        #expect(model.decisionVariant == V([.platformChrome, .hlsTarget]))
        #expect(reports.reports.count == 1)
    }

    /// Step 4.1b (4.1a's open minor): Back as the check's last request returns keeps no winner and writes no file.
    @Test func backAsTheLastRequestReturnsKeepsNothing() async throws {
        let (model, stub, _, _, reports) = makeModel(accepts: Self.chrome)
        let last = V.checkOrder.count - 1
        stub.onSend = { index in
            guard index == last else { return }
            await MainActor.run { _ = model.handle(.back) }
        }
        model.open()
        await model.loadTask?.value
        _ = model.handle(.menu)
        let index = try #require(model.tools.firstIndex(of: .decisionCheck))
        for _ in 0..<index { _ = model.handle(.down) }
        _ = model.handle(.select)
        let task = try #require(model.decisionCheckTask)
        await task.value
        // Every request was answered; the Back still wins.
        #expect(stub.requests.count == V.checkOrder.count)
        #expect(model.notice == "Decision Check stopped.")
        #expect(model.decisionVariant == .baseline)
        #expect(!model.decisionChecked)
        #expect(model.decisionCheckRows == nil)
        #expect(reports.reports.isEmpty)
    }

    /// QA Q4: leaving a playback while its automatic check runs: no winner, no file; the next playback checks.
    @Test func leavingDuringTheAutomaticCheckLeavesItUndone() async throws {
        let (model, stub, player, _, reports) = makeModel(accepts: Self.chrome)
        stub.holding = true
        model.open()
        await model.loadTask?.value
        _ = model.handle(.right)
        _ = model.handle(.select)
        #expect(model.playback == .starting)
        let task = try #require(model.playTask)
        _ = model.handle(.back)
        await task.value
        #expect(model.playback == .none)
        #expect(!model.decisionChecked)
        #expect(model.decisionVariant == .baseline)
        #expect(reports.reports.isEmpty)
        #expect(player.plays.isEmpty)
        stub.holding = false
        _ = model.handle(.select)
        await model.playTask?.value
        #expect(model.decisionChecked)
        #expect(model.decisionVariant == V([.platformChrome, .hlsTarget]))
        #expect(reports.reports.count == 1)
        #expect(player.plays.count == 1)
    }

    private func playFirst(_ model: PlexProbeModel) async {
        model.open()
        await model.loadTask?.value
        _ = model.handle(.right)
        _ = model.handle(.select)
        await model.playTask?.value
    }

    @Test func theSessionRemembersTheWinner() async throws {
        let (model, stub, player, saved, reports) = makeModel {
            $0.value(forHTTPHeaderField: "X-Plex-Client-Profile-Name") == "Generic"
        }
        await playFirst(model)
        // The check (the first variant converts), then the direct decision with it.
        #expect(stub.requests.count == 2)
        #expect(model.decisionVariant == V([.clientProfileGeneric, .hlsTarget]))
        #expect(model.decisionChecked)
        #expect(model.decisionCanTranscode)
        #expect(model.decisionText == "Direct play OK.")
        #expect(player.plays.count == 1)
        #expect(reports.reports.map(\.winner) == ["client-profile-generic+hls-target"])
        // Step 4.1b: the direct decision carries the target and a direct-play profile in the query.
        let directRequest = try #require(stub.requests.last)
        #expect(directRequest.url?.query()?.contains("directPlay=1") == true)
        #expect(directRequest.url?.query(percentEncoded: true)?.hasSuffix(
            "X-Plex-Client-Profile-Extra=\(Self.encoded([V.hlsTargetDirective(), V.directPlayDirective]))") == true)
        player.onEvent?(.playing(milliseconds: 5))
        #expect(model.record?.decisionVariant == "client-profile-generic+hls-target")
        #expect(model.record?.decisionStatus == nil)
        #expect(model.record?.renderer == "gpu-next")
        // The next playback asks once, with the winner.
        _ = model.handle(.back)
        _ = model.handle(.back)
        _ = model.handle(.select)
        await model.playTask?.value
        #expect(stub.requests.count == 3)
        #expect(stub.requests.last?.value(forHTTPHeaderField: "X-Plex-Client-Profile-Name") == "Generic")
        // A transcode decision uses it too.
        player.onEvent?(.playing(milliseconds: 5))
        _ = model.handle(.menu)
        let target = try #require(model.menuItems.firstIndex(of: .transcode(.audio6chAC3)))
        for _ in 0..<target { _ = model.handle(.down) }
        _ = model.handle(.select)
        await model.playTask?.value
        #expect(stub.requests.count == 4)
        #expect(stub.requests.last?.value(forHTTPHeaderField: "X-Plex-Client-Profile-Name") == "Generic")
        #expect(stub.requests.last?.value(forHTTPHeaderField: "X-Plex-Session-Identifier") == Self.session)
        #expect(model.record?.decisionVariant == "client-profile-generic+hls-target")
        #expect(saved.records.allSatisfy { $0.decisionVariant == "client-profile-generic+hls-target" })
    }

    @Test func whenNothingWorksPlaybackGoesOnAndTheRecordSaysSo() async throws {
        let (model, stub, player, saved, reports) = makeModel { _ in false }
        await playFirst(model)
        #expect(stub.requests.count == 11)
        #expect(model.decisionVariant == .baseline)
        #expect(player.plays.count == 1)
        #expect(reports.reports.first?.winner == nil)
        #expect(model.record?.decisionStatus == 400)
        #expect(model.record?.decisionVariant == "baseline")
        // Later decisions: the baseline, once.
        model.close()
        #expect(saved.records.last?.decisionStatus == 400)
        await playFirst(model)
        #expect(stub.requests.count == 12)
        // A refused transcode decision still fails on screen as before.
        player.onEvent?(.playing(milliseconds: 5))
        _ = model.handle(.menu)
        let target = try #require(model.menuItems.firstIndex(of: .transcode(.video1080p8M)))
        for _ in 0..<target { _ = model.handle(.down) }
        _ = model.handle(.select)
        await model.playTask?.value
        #expect(model.playback == .failed("The server answered 400 to the decision."))
        #expect(model.record?.decisionStatus == 400)
        #expect(model.record?.decisionVariant == "baseline")
    }

    @Test func theToolsMenusDecisionCheckShowsTheTable() async throws {
        let (model, stub, player, _, reports) = makeModel(accepts: Self.chrome)
        model.open()
        await model.loadTask?.value
        _ = model.handle(.menu)
        let index = try #require(model.tools.firstIndex(of: .decisionCheck))
        for _ in 0..<index { _ = model.handle(.down) }
        _ = model.handle(.select)
        #expect(model.isRunningDecisionCheck)
        await model.decisionCheckTask?.value
        #expect(stub.requests.count == 10)
        #expect(model.decisionCheckRows?.map(\.status) == [400, 200, 400, 400, 200, 400, 400, 400, 400, 200])
        #expect(model.decisionVariant == V([.platformChrome, .hlsTarget]))
        #expect(reports.reports.first?.mode == .all)
        #expect(player.plays.isEmpty, "the check plays nothing")
        // Step 4.4: Up/Down move through the table, stopping at its ends; the view keeps that row on screen.
        #expect(model.decisionCheckIndex == 0)
        _ = model.handle(.up)
        #expect(model.decisionCheckIndex == 0)
        for _ in 0..<15 { _ = model.handle(.down) }
        #expect(model.decisionCheckIndex == 9)
        #expect(model.decisionCheckRows != nil, "Up/Down don't close the table")
        let window = PlexProbeRowWindow.make(count: 10, focused: model.decisionCheckIndex,
                                             capacity: PlexProbeLayout.listCapacity)
        #expect(window.range.contains(9) && window.hiddenBelow == 0 && window.hiddenAbove == 3)
        // Back closes the table; the next playback asks once, the winner's way.
        #expect(model.handle(.back) == .handled)
        #expect(model.decisionCheckRows == nil)
        _ = model.handle(.right)
        _ = model.handle(.select)
        await model.playTask?.value
        #expect(stub.requests.count == 11)
        #expect(stub.requests.last?.value(forHTTPHeaderField: "X-Plex-Platform") == "Chrome")
    }

    // MARK: The check's sessions (step 4.1b fix round)

    private static let stopKey = "GET \(PlexProbeFixtures.host)/video/:/transcode/universal/stop"

    private static func sessionID(_ request: URLRequest) -> String? {
        URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "session" }?.value
    }

    private func openDecisionCheck(_ model: PlexProbeModel) async throws {
        model.open()
        await model.loadTask?.value
        _ = model.handle(.menu)
        let index = try #require(model.tools.firstIndex(of: .decisionCheck))
        for _ in 0..<index { _ = model.handle(.down) }
        _ = model.handle(.select)
    }

    /// Waits (bounded) until the fake server has had `count` stops.
    private func stops(_ fake: FakePlexServer, reach count: Int) async -> [URLRequest] {
        let deadline = Date().addingTimeInterval(2)
        while fake.count(Self.stopKey) < count, Date() < deadline { try? await Task.sleep(for: .milliseconds(5)) }
        return fake.requests.filter { FakePlexServer.key($0) == Self.stopKey }
    }

    @Test func eachVariantHasItsOwnSessionAndItsStop() async throws {
        let (model, stub, _, _, _, fake) = makeModelAndServer(makeSessionID: PlexProbeTranscode.makeSessionID,
                                                              accepts: Self.chrome)
        try await openDecisionCheck(model)
        await model.decisionCheckTask?.value
        let decisions = stub.requests
        #expect(decisions.count == V.checkOrder.count)
        let ids = decisions.compactMap(Self.sessionID)
        #expect(ids.count == decisions.count)
        #expect(Set(ids).count == ids.count, "a fresh id per variant")
        #expect(ids.allSatisfy(PlexProbeTranscode.isSessionID))
        // Every answered decision's stop was sent before the check ended: one each, the same id and identity.
        let stopRequests = fake.requests.filter { FakePlexServer.key($0) == Self.stopKey }
        #expect(stopRequests.count == decisions.count)
        #expect(stopRequests.compactMap(Self.sessionID) == ids)
        for (decision, stop) in zip(decisions, stopRequests) {
            for header in ["X-Plex-Platform", "X-Plex-Client-Profile-Name", "X-Plex-Device-Name", "X-Plex-Session-Identifier"] {
                #expect(stop.value(forHTTPHeaderField: header) == decision.value(forHTTPHeaderField: header), "\(header)")
            }
        }
        #expect(fake.count(Self.startKey) == 0, "the check never starts a transcode")
    }

    /// Back mid-check: every decision sent still gets its stop, the in-flight one's included.
    @Test func backMidCheckStillStopsEverySessionSent() async throws {
        let (model, stub, _, _, reports, fake) = makeModelAndServer(makeSessionID: PlexProbeTranscode.makeSessionID,
                                                                    accepts: Self.chrome)
        stub.onSend = { index in
            guard index == 3 else { return }
            await MainActor.run { _ = model.handle(.back) }
        }
        try await openDecisionCheck(model)
        await model.decisionCheckTask?.value
        #expect(stub.requests.count == 4)
        let stopRequests = await stops(fake, reach: 4)
        #expect(stopRequests.count == 4)
        #expect(Set(stopRequests.compactMap(Self.sessionID)) == Set(stub.requests.compactMap(Self.sessionID)))
        #expect(reports.reports.isEmpty)
        #expect(fake.count(Self.startKey) == 0)
        // Back while a decision gets no answer at all (held, then cancelled): its stop goes out too.
        stub.holding = true
        stub.onSend = nil
        _ = model.handle(.menu)
        let index = try #require(model.tools.firstIndex(of: .decisionCheck))
        for _ in 0..<index { _ = model.handle(.down) }
        _ = model.handle(.select)
        let task = try #require(model.decisionCheckTask)
        while stub.requests.count < 5 { try await Task.sleep(for: .milliseconds(5)) }
        #expect(model.handle(.back) == .handled)
        await task.value
        let all = await stops(fake, reach: 5)
        #expect(all.count == 5)
        #expect(all.compactMap(Self.sessionID).contains(try #require(Self.sessionID(stub.requests[4]))))
    }

    // MARK: No start.m3u8 without a conversion (step 4.1b)

    private func playTranscodeRow(_ model: PlexProbeModel, _ player: StubProbePlayer,
                                  _ request: PlexProbeTranscode.Request) async throws {
        player.onEvent?(.playing(milliseconds: 5))
        _ = model.handle(.menu)
        let target = try #require(model.menuItems.firstIndex(of: .transcode(request)))
        for _ in 0..<target { _ = model.handle(.down) }
        _ = model.handle(.select)
        await model.playTask?.value
    }

    /// The user's run: the transcode decision answered 200 with 2000 / 4005; start.m3u8 must not be asked.
    @Test func aDecisionWithoutAConversionAsksNoStart() async throws {
        let (model, stub, player, saved, reports, fake) = makeModelAndServer(converts: { _ in false }) { _ in true }
        await playFirst(model)
        // The whole check (none converts), then the direct decision with the first accepted variant.
        #expect(stub.requests.count == 11)
        #expect(!model.decisionCanTranscode)
        #expect(model.decisionVariant == V([.clientProfileGeneric, .hlsTarget]))
        #expect(reports.reports.first?.winner == nil)
        #expect(reports.reports.first?.accepted == "client-profile-generic+hls-target")
        #expect(player.plays.count == 1, "direct playback goes on whatever the decision says")
        for (index, request) in [PlexProbeTranscode.Request.video1080p8M, .audio6chAC3].enumerated() {
            if index > 0 {
                // Direct playback again, for the next row.
                _ = model.handle(.select)
                await model.playTask?.value
            }
            try await playTranscodeRow(model, player, request)
            #expect(fake.count(Self.startKey) == 0, "\(request)")
            #expect(model.playback == .failed("No way of asking found a conversion (Decision Check), so the transcode wasn't started."))
            // The server's text on screen only.
            #expect(model.decisionText?.contains("No conversion profile found for protocol hls") == true)
            #expect(model.record?.decision?.transcodeCode == 4005)
            _ = model.handle(.back)
        }
        // The files hold no text from the answers: the check's table and the records' fields other than the decision
        // facts (which keep the server's texts, as since step 2.4; L19's results file).
        let table = String(decoding: try C.encoder().encode(try #require(reports.reports.first)), as: UTF8.self)
        for word in ["Neither", "convert", "profile found", "disabled"] { #expect(!table.contains(word)) }
        model.close()
        for record in saved.records {
            var stripped = record
            stripped.decision = nil
            let line = String(decoding: try PlexProbeResults.line(stripped), as: UTF8.self)
            for word in ["Neither", "profile found", "disabled"] { #expect(!line.contains(word), "\(word)") }
        }
    }

    /// A winner that converts, but this row's own decision doesn't: still no start.m3u8.
    @Test func aRowWhoseOwnDecisionCantConvertAsksNoStart() async throws {
        // Converts only for the check's request (the 1080p row's: it carries videoResolution).
        let (model, _, player, _, _, fake) = makeModelAndServer(
            converts: { $0.url?.query()?.contains("videoResolution=") == true }) { _ in true }
        await playFirst(model)
        #expect(model.decisionCanTranscode)
        try await playTranscodeRow(model, player, .audio6chAC3)
        #expect(fake.count(Self.startKey) == 0)
        #expect(model.playback == .failed("The server can't convert this file for this request, so the transcode wasn't started."))
    }

    /// A decision that converts goes on to start.m3u8, with the same query (the extra included) as the decision.
    @Test func aDecisionThatConvertsAsksStartTheSameWay() async throws {
        let (model, stub, player, _, _, fake) = makeModelAndServer { _ in true }
        await playFirst(model)
        try await playTranscodeRow(model, player, .audio6chAC3)
        #expect(fake.count(Self.startKey) == 1)
        let start = try #require(fake.requests.last { FakePlexServer.key($0) == Self.startKey })
        let decision = try #require(stub.requests.last)
        #expect(start.url?.query(percentEncoded: true) == decision.url?.query(percentEncoded: true))
        #expect(start.url?.query()?.removingPercentEncoding?.contains("audioCodec=ac3&replace=true") == true)
        // The fake answers 500: the failure says so (the body's summary goes to the log only).
        #expect(model.playback == .failed("The server answered 500 to start.m3u8."))
    }

    @Test func theVerdictSheetLeftIsRecordedAsSkipped() async {
        let (model, _, player, saved, _) = makeModel { _ in true }
        await playFirst(model)
        player.onEvent?(.playing(milliseconds: 5))
        _ = model.handle(.back)
        #expect(model.overlay == .verdict)
        _ = model.handle(.back)
        #expect(saved.records.last?.verdict == .skipped)
        // Never asked (failed before a frame): no verdict at all.
        _ = model.handle(.select)
        await model.playTask?.value
        player.onEvent?(.failed("x"))
        _ = model.handle(.back)
        #expect(saved.records.count == 2)
        #expect(saved.records.last?.verdict == nil)
        // Home while the sheet shows: skipped too.
        _ = model.handle(.select)
        await model.playTask?.value
        player.onEvent?(.playing(milliseconds: 5))
        _ = model.handle(.back)
        model.close()
        #expect(saved.records.last?.verdict == .skipped)
    }

    // MARK: Records

    @Test func theRecordRoundTripsTheNewFields() throws {
        var record = PlexProbeResultsTests.sampleRecord(verdict: .skipped)
        record.decision = nil
        record.decisionStatus = 400
        record.decisionVariant = "platform-chrome"
        record.renderer = "gpu-next"
        let line = try PlexProbeResults.line(record)
        #expect(PlexProbeResults.records(in: line) == [record])
        let text = String(decoding: line, as: UTF8.self)
        #expect(text.contains(#""verdict":{"rating":"skipped","tags":[]}"#))
        #expect(text.contains(#""decisionStatus":400"#))
        #expect(text.contains(#""renderer":"gpu-next""#))
        // Step 4.4: version 4.
        #expect(text.contains(#""version":4"#))
        // A version 1 line still reads.
        let old = text.replacingOccurrences(of: #""version":4"#, with: #""version":1"#)
            .replacingOccurrences(of: #""renderer":"gpu-next","#, with: "")
        #expect(PlexProbeResults.records(in: Data(old.utf8)).first?.renderer == nil)
    }

    // MARK: Transcode fixes (B)

    @Test func videoQualityIsInTheSpecsRange() {
        for request in PlexProbeTranscode.Request.allCases {
            let items = PlexProbeTranscode.queryItems(request, ratingKey: "1", mediaIndex: 0, session: Self.session)
            if let quality = items.first(where: { $0.name == "videoQuality" })?.value {
                #expect((0...99).contains(Int(quality) ?? -1))
            }
        }
        #expect(PlexProbeTranscode.videoQuality == 99)
    }

    @Test func theAC3TargetNamesAVideoCodec() {
        let directive = PlexProbeTranscode.profileExtra(.audio6chAC3, container: "mkv")[0]
        #expect(directive.hasPrefix("add-transcode-target-codec("))
        #expect(directive.contains("videoCodec=h264"))
        #expect(directive.contains("audioCodec=ac3"))
        #expect(!directive.contains(","))
    }

    // MARK: The renderer (C)

    @Test func theRendererLineIsReadAndPassedOn() {
        typealias R = PlexProbeRendererReport
        #expect(R.module == "libmpv_render")
        #expect(R.renderer(level: "v", line: "[libmpv_render] Using the gpu-next renderer.") == "gpu-next")
        #expect(R.renderer(level: "v", line: "[libmpv_render] Using the gpu renderer.") == "gpu")
        #expect(R.renderer(level: "v", line: "[libmpv_render] Using the sw renderer.") == nil)
        // Security low 2: only mpv's render module, at verbose level, the whole line.
        #expect(R.renderer(level: "warn", line: "[ffmpeg/demuxer] Using the gpu renderer.") == nil)
        #expect(R.renderer(level: "v", line: "[ffmpeg/demuxer] Using the gpu renderer.") == nil)
        #expect(R.renderer(level: "warn", line: "[libmpv_render] Using the gpu renderer.") == nil)
        #expect(R.renderer(level: "v", line: "[libmpv_render] x Using the gpu renderer.") == nil)
        #expect(R.renderer(level: "v", line: "Using the gpu renderer.") == nil)
        #expect(MPVLogText.forwards(level: "v", text: "Using the gpu-next renderer."))
        #expect(!MPVLogText.forwards(level: "v", text: "title: Using the gpu-next renderer. more"))
        #expect(!MPVLogText.forwards(level: "v", text: "Loading hwdec drivers"))
        let snapshot = PlexProbeSnapshot(properties: [:], render: PlexProbeResults.RenderTotals(), renderer: "default",
                                         drawnRenderer: "gpu-next")
        let lines = PlexProbeView.statsLines(snapshot, firstFrame: nil, decision: nil, paused: false)
        #expect(lines.contains { $0.hasPrefix("Renderer: default → gpu-next") })
    }

    /// Security low 2: the player takes the renderer from mpv's render module only.
    @Test func anotherModulesLineDoesntSetTheRenderer() {
        let player = PlexProbePlayer(caFile: nil)
        player.handle(.log(level: "warn", text: "[ffmpeg/demuxer] Using the gpu renderer."))
        #expect(player.drawnRenderer == nil)
        player.handle(.log(level: "v", text: "[libmpv_render] Using the gpu-next renderer."))
        #expect(player.drawnRenderer == "gpu-next")
        player.handle(.log(level: "error", text: "[ffmpeg/demuxer] Using the gpu renderer."))
        #expect(player.drawnRenderer == "gpu-next")
    }

    // MARK: The full decode (C)

    @Test func theFullDecodeIsARealBitmapAtFullSize() throws {
        let image = try #require(PlexProbeImages.fullDecode(PlexProbeImagesTests.jpeg))
        #expect(image.width == 20 && image.height == 30)
        // The pixels are ours: a bitmap drawn at full size, 4 bytes a pixel, its data readable now.
        #expect(image.bitsPerPixel == 32)
        #expect(image.bytesPerRow * image.height >= 20 * 30 * 4)
        #expect(image.alphaInfo == .noneSkipLast)
        let data = try #require(image.dataProvider?.data)
        #expect(CFDataGetLength(data) >= 20 * 30 * 4)
        // Still JPEG only.
        #expect(PlexProbeImages.fullDecode(PlexProbeImagesTests.png) == nil)
        #expect(PlexProbeImages.fullDecode(Data()) == nil)
    }

    /// Security low 3: a JPEG whose header declares 8000 × 8000 (64 megapixels; ImageIO itself refuses to read a header
    /// as large as 60000 × 60000) is refused before a bitmap is made.
    @Test func aHugeDeclaredSizeIsRefused() throws {
        var bytes = [UInt8](PlexProbeImagesTests.jpeg)
        // The frame header (SOF0 or SOF2): FF C0/C2, length (2), precision (1), height (2), width (2).
        let sof = try #require(bytes.indices.dropLast().first { bytes[$0] == 0xFF && (bytes[$0 + 1] == 0xC0 || bytes[$0 + 1] == 0xC2) })
        for offset in [sof + 5, sof + 7] {
            bytes[offset] = 0x1F
            bytes[offset + 1] = 0x40
        }
        let huge = Data(bytes)
        // Still a JPEG with a readable header: refused for its size.
        #expect(PlexProbeImages.isJPEG(huge))
        let properties = CGImageSourceCreateWithData(huge as CFData, nil)
            .flatMap { CGImageSourceCopyPropertiesAtIndex($0, 0, nil) as? [CFString: Any] }
        #expect(properties?[kCGImagePropertyPixelWidth] as? Int == 8000)
        let clock = ContinuousClock()
        let started = clock.now
        #expect(PlexProbeImages.fullDecode(huge) == nil)
        // 8000² × 4 bytes would be 256 MB: refused at once, not after trying.
        #expect(clock.now - started < .seconds(1))
        #expect(PlexProbeImages.maxFullDecodePixels == 4096 * 4096)
    }
}
#endif
