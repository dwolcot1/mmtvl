#if MMTVL_DEV || DEBUG
import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import MMTVL

/// M17 step 4.1a: the decision variants, the decision check (stub transport, `.example` hosts, a fake token), the
/// record's new fields, the transcode fixes, the renderer line and the forced full decode.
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

    @Test func theCheckOrder() {
        #expect(V.checkOrder.map(\.name) == ["baseline", "client-profile-generic", "platform-chrome", "ascii-device-name",
                                             "subtitles-auto", "has-mde", "encoded-path", "all"])
    }

    // MARK: The check

    /// Answers 200 only to requests `accepts` likes, else `refusal`; records every request.
    nonisolated final class Stub: @unchecked Sendable {
        private let lock = NSLock()
        private var log: [URLRequest] = []
        let accepts: @Sendable (URLRequest) -> Bool
        let refusal: Int
        let body: String

        init(refusal: Int = 400, body: String = "<html><body>Bad Request</body></html>",
             accepts: @escaping @Sendable (URLRequest) -> Bool) {
            self.accepts = accepts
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
            let fails = lock.withLock { () -> Bool in
                log.append(request)
                guard _failFirst > 0 else { return false }
                if _failFirst != Int.max { _failFirst -= 1 }
                return true
            }
            if holding { try await Task.sleep(for: .seconds(30)) }
            if fails { throw URLError(.timedOut) }
            return accepts(request) ? (Data(Self.decisionJSON.utf8), 200) : (Data(body.utf8), refusal)
        }

        static let decisionJSON = """
            {"MediaContainer":{"generalDecisionCode":1000,"generalDecisionText":"Direct play OK.",
              "directPlayDecisionCode":1000,"Metadata":[{"Media":[{"Part":[{"decision":"directplay"}]}]}]}}
            """
    }

    private func run(_ mode: C.Mode, _ stub: Stub) async throws -> (C.Outcome, [String]) {
        var lines: [String] = []
        let outcome = try await C.run(mode: mode, date: Date(timeIntervalSince1970: 1_796_000_000),
                                      send: { variant in try await stub.send(self.direct(variant)) },
                                      log: { lines.append($0) })
        return (outcome, lines)
    }

    private static let chrome: @Sendable (URLRequest) -> Bool = { $0.value(forHTTPHeaderField: "X-Plex-Platform") == "Chrome" }

    @Test func theCheckStopsAtTheFirstSuccess() async throws {
        let stub = Stub(accepts: Self.chrome)
        let (outcome, lines) = try await run(.firstSuccess, stub)
        #expect(stub.requests.count == 3)
        #expect(outcome.report.rows == [C.Row(variant: "baseline", status: 400),
                                        C.Row(variant: "client-profile-generic", status: 400),
                                        C.Row(variant: "platform-chrome", status: 200)])
        #expect(outcome.winner == V([.platformChrome]))
        #expect(outcome.report.winner == "platform-chrome")
        #expect(outcome.winnerBody.flatMap { try? PlexProbeAPI.decodeDecision($0) }?.generalDecisionCode == 1000)
        #expect(lines.contains("Probe: decision check baseline: 400"))
        #expect(lines.contains("Probe: decision check platform-chrome: 200"))
        #expect(lines.last == "Probe: decisions use platform-chrome")
        // A 2xx baseline: one request.
        let fine = Stub { _ in true }
        let (first, _) = try await run(.firstSuccess, fine)
        #expect(fine.requests.count == 1)
        #expect(first.winner == .baseline)
    }

    @Test func theFullTableAsksEveryVariant() async throws {
        let stub = Stub(accepts: Self.chrome)
        let (outcome, _) = try await run(.all, stub)
        #expect(stub.requests.count == 8)
        #expect(outcome.report.rows.map(\.variant) == V.checkOrder.map(\.name))
        #expect(outcome.report.rows.map(\.status) == [400, 400, 200, 400, 400, 400, 400, 200])
        // The winner is the first in the order.
        #expect(outcome.winner == V([.platformChrome]))
    }

    @Test func nothingWorks() async throws {
        let stub = Stub { _ in false }
        let (outcome, lines) = try await run(.firstSuccess, stub)
        #expect(stub.requests.count == 8)
        #expect(outcome.winner == nil)
        #expect(outcome.report.winner == nil)
        #expect(lines.last == "Probe: decision check: no variant worked")
        #expect(lines.filter { $0.contains(" body: ") }.count == 8)
        #expect(lines.contains("Probe: decision check baseline body: \(stub.body.utf8.count) bytes, html, root html"))
    }

    /// QA Q4: a variant with no answer is a 0 row, and the check goes on.
    @Test func aVariantWithNoAnswerIsAZeroRow() async throws {
        let stub = Stub { _ in true }
        stub.failFirst = 1
        let (outcome, lines) = try await run(.firstSuccess, stub)
        #expect(outcome.report.rows == [C.Row(variant: "baseline", status: 0),
                                        C.Row(variant: "client-profile-generic", status: 200)])
        #expect(outcome.winner == V([.clientProfileGeneric]))
        // No body line for a variant that got no answer.
        #expect(!lines.contains { $0.hasPrefix("Probe: decision check baseline body") })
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
                              rows: [C.Row(variant: "baseline", status: 400), C.Row(variant: "platform-chrome", status: 200)],
                              winner: "platform-chrome")
        try C.save(report, to: url)
        #expect(C.read(from: url) == report)
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        #expect((attributes[.posixPermissions] as? Int) == 0o600)
        let text = String(decoding: try Data(contentsOf: url), as: UTF8.self)
        #expect(!text.contains("example") && !text.contains(F.token))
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
    private func makeModel(accepts: @escaping @Sendable (URLRequest) -> Bool)
        -> (PlexProbeModel, Stub, StubProbePlayer, PlexProbeControlsTests.Saved, ReportBox) {
        let fake = F.fakeServer()
        let stub = Stub(accepts: accepts)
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
            sleep: { _ in }, makeSessionID: { Self.session }, saveDecisionCheck: { reports.reports.append($0) }))
        return (model, stub, player, saved, reports)
    }

    final class ReportBox { var reports: [PlexProbeDecisionCheck.Report] = [] }

    /// QA Q2: a check where nothing answered isn't done; the next playback checks again.
    @Test func aCheckWithNoAnswersRunsAgain() async {
        let (model, stub, player, saved, reports) = makeModel { _ in true }
        stub.failFirst = Int.max
        await playFirst(model)
        #expect(stub.requests.count == 8)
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
        #expect(stub.requests.count == 9)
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
        // 8 unanswered, then the check (baseline 400, profile 200), then the transcode decision with the winner.
        #expect(stub.requests.count == 11)
        #expect(model.decisionChecked)
        let last = try #require(stub.requests.last)
        #expect(last.value(forHTTPHeaderField: "X-Plex-Session-Identifier") == Self.session)
        #expect(last.value(forHTTPHeaderField: "X-Plex-Client-Profile-Name") == "Generic")
        // The check itself opened no session.
        #expect(stub.requests.dropLast().allSatisfy { $0.value(forHTTPHeaderField: "X-Plex-Session-Identifier") == nil })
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
        #expect(model.decisionCheckRows?.count == 8)
        #expect(model.decisionVariant == V([.platformChrome]))
        #expect(reports.reports.count == 1)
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
        #expect(model.decisionVariant == V([.platformChrome]))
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
        // The first decision is the check: the baseline, then the profile name, which works.
        #expect(stub.requests.count == 2)
        #expect(model.decisionVariant == V([.clientProfileGeneric]))
        #expect(model.decisionChecked)
        #expect(model.decisionText == "Direct play OK.")
        #expect(player.plays.count == 1)
        #expect(reports.reports.map(\.winner) == ["client-profile-generic"])
        player.onEvent?(.playing(milliseconds: 5))
        #expect(model.record?.decisionVariant == "client-profile-generic")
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
        #expect(model.record?.decisionVariant == "client-profile-generic")
        #expect(saved.records.allSatisfy { $0.decisionVariant == "client-profile-generic" })
    }

    @Test func whenNothingWorksPlaybackGoesOnAndTheRecordSaysSo() async throws {
        let (model, stub, player, saved, reports) = makeModel { _ in false }
        await playFirst(model)
        #expect(stub.requests.count == 8)
        #expect(model.decisionVariant == .baseline)
        #expect(player.plays.count == 1)
        #expect(reports.reports.first?.winner == nil)
        #expect(model.record?.decisionStatus == 400)
        #expect(model.record?.decisionVariant == "baseline")
        // Later decisions: the baseline, once.
        model.close()
        #expect(saved.records.last?.decisionStatus == 400)
        await playFirst(model)
        #expect(stub.requests.count == 9)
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
        #expect(stub.requests.count == 8)
        #expect(model.decisionCheckRows?.map(\.status) == [400, 400, 200, 400, 400, 400, 400, 200])
        #expect(model.decisionVariant == V([.platformChrome]))
        #expect(reports.reports.first?.mode == .all)
        #expect(player.plays.isEmpty, "the check plays nothing")
        // Back closes the table; the next playback asks once, the winner's way.
        #expect(model.handle(.back) == .handled)
        #expect(model.decisionCheckRows == nil)
        _ = model.handle(.right)
        _ = model.handle(.select)
        await model.playTask?.value
        #expect(stub.requests.count == 9)
        #expect(stub.requests.last?.value(forHTTPHeaderField: "X-Plex-Platform") == "Chrome")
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
        #expect(text.contains(#""version":2"#))
        // A version 1 line still reads.
        let old = text.replacingOccurrences(of: #""version":2"#, with: #""version":1"#)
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
