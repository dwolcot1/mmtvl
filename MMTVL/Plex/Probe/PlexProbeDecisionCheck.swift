#if MMTVL_DEV || DEBUG
import Foundation

/// M17 step 4.1a: one way of asking `/video/:/transcode/universal/decision`. The dry run (2026-12-09) got 400 to every
/// decision, direct and transcode alike, while the same headers worked for sections, metadata and posters. The cause
/// isn't known, so each candidate is one change to the request (header or query), and the probe tries them itself
/// (`PlexProbeDecisionCheck`). `baseline` changes nothing: its requests are the ones the probe sent before, byte for
/// byte. Header tweaks apply to every request of a transcode session (decision, `start.m3u8`, playlists, stop), so the
/// server sees one client throughout; query tweaks to the decision and `start.m3u8`. `PlexAPI.headers` is unchanged
/// for every other caller.
///
/// Step 4.1b: the user's Decision Check (2026-12-09) cleared the 400 with `client-profile-generic`, `platform-chrome`
/// and `all`, but a transcode decision then said "No conversion profile found for protocol hls": those profiles have
/// no HLS transcode target. `hlsTarget` gives the server one (`hlsTargetDirective`) in `X-Plex-Client-Profile-Extra`.
nonisolated struct PlexProbeDecisionVariant: Hashable, Sendable {
    /// The order of a variant's name parts (the check's own order is `checkOrder`).
    enum Tweak: String, CaseIterable, Sendable {
        /// `X-Plex-Client-Profile-Name: Generic`: no client profile may match "macOS" / "MMTVL".
        case clientProfileGeneric = "client-profile-generic"
        /// `X-Plex-Platform: Chrome`, as python-plexapi and plex-for-kodi send.
        case platformChrome = "platform-chrome"
        /// `X-Plex-Device-Name: Mac`: this Mac's own name isn't plain ASCII.
        case asciiDeviceName = "ascii-device-name"
        /// `subtitles=auto` for a direct decision, `burn` for a transcode (instead of `none`).
        case subtitlesAuto = "subtitles-auto"
        /// `hasMDE=1` and `mediaBufferSize=50000`, as plex-for-kodi adds them.
        case mde = "has-mde"
        /// The `path` value percent-encoded (`%2Flibrary%2Fmetadata%2F<id>`).
        case encodedPath = "encoded-path"
        /// Step 4.1b: `hlsTargetDirective` first in `X-Plex-Client-Profile-Extra`, and the whole extra sent as a query
        /// parameter (percent-encoded like JavaScript's `encodeURIComponent`) instead of a header, as the open clients
        /// that send this directive do (plex-api crate `server/transcode/mod.rs`; a Plex forum client thread).
        case hlsTarget = "hls-target"
    }

    /// Which request a variant is applied to: `subtitlesAuto` differs.
    enum Kind: Sendable { case direct, transcode }

    static let plainDeviceName = "Mac"
    static let mediaBufferSize = "50000"
    static let profileExtraName = "X-Plex-Client-Profile-Extra"
    /// The HLS target's audio codecs, unless a request asks for one of its own (the AC-3 row: `ac3`).
    static let hlsAudioCodecs = ["aac", "ac3", "eac3"]

    /// Step 4.1b: the HLS transcode target (`replace=true`: the server drops the profile's own transcode targets
    /// first, as the plex-api crate does for its first target). Grammar from the plex-api crate and the Plex forum's
    /// client threads (`add-transcode-target(type=…&context=streaming&protocol=hls&container=mpegts&…)`); codec
    /// lists comma-separated as there. **Unverified** that the user's server reads it: the Decision Check says.
    static func hlsTargetDirective(audioCodecs: [String] = hlsAudioCodecs) -> String {
        "add-transcode-target(type=videoProfile&context=streaming&protocol=hls&container=mpegts&videoCodec=h264"
            + "&audioCodec=\(audioCodecs.joined(separator: ","))&replace=true)"
    }

    /// `encodeURIComponent`'s unreserved set: everything else (`&`, `=`, `+`, `,`, …) is percent-encoded, so the
    /// server can't read the directives' `+` as a space or their `&` as the next parameter.
    static let uriComponentAllowed = CharacterSet(charactersIn:
        "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.!~*'()")

    /// In `Tweak.allCases` order, no repeats.
    let tweaks: [Tweak]

    init(_ tweaks: [Tweak]) {
        self.tweaks = Tweak.allCases.filter(tweaks.contains)
    }

    static let baseline = PlexProbeDecisionVariant([])
    static let combined = PlexProbeDecisionVariant(Tweak.allCases)
    /// Step 4.1b: the check's order. First the two identities the server accepted (2026-12-09) with the HLS target,
    /// the most likely to transcode; then 4.1a's table as it was (the baseline, each older tweak alone), then all of
    /// them together (which includes the HLS target).
    static let checkOrder: [PlexProbeDecisionVariant] = [
        PlexProbeDecisionVariant([.clientProfileGeneric, .hlsTarget]),
        PlexProbeDecisionVariant([.platformChrome, .hlsTarget]),
        .baseline,
    ] + Tweak.allCases.filter { $0 != .hlsTarget }.map { PlexProbeDecisionVariant([$0]) } + [.combined]

    /// For the log, the screen and the files: "baseline", a tweak's name, or "all".
    var name: String {
        if tweaks.isEmpty { return "baseline" }
        if tweaks.count == Tweak.allCases.count { return "all" }
        return tweaks.map(\.rawValue).joined(separator: "+")
    }

    func has(_ tweak: Tweak) -> Bool { tweaks.contains(tweak) }

    /// The header tweaks, on top of `PlexAPI.headers`.
    func applyHeaders(to request: inout URLRequest) {
        if has(.clientProfileGeneric) { request.setValue("Generic", forHTTPHeaderField: "X-Plex-Client-Profile-Name") }
        if has(.platformChrome) { request.setValue("Chrome", forHTTPHeaderField: "X-Plex-Platform") }
        if has(.asciiDeviceName) { request.setValue(Self.plainDeviceName, forHTTPHeaderField: "X-Plex-Device-Name") }
    }

    /// The query tweaks: `subtitles` changed in place, the MDE items appended.
    func queryItems(_ items: [URLQueryItem], kind: Kind) -> [URLQueryItem] {
        var items = items
        if has(.subtitlesAuto), let index = items.firstIndex(where: { $0.name == "subtitles" }) {
            items[index].value = kind == .direct ? "auto" : "burn"
        }
        if has(.mde) {
            items += [URLQueryItem(name: "hasMDE", value: "1"),
                      URLQueryItem(name: "mediaBufferSize", value: Self.mediaBufferSize)]
        }
        return items
    }

    /// Step 4.1b: what mpv plays directly, as one direct-play profile, for a direct decision with `hlsTarget`: the
    /// user's run (2026-12-09) got direct play 3000 ("Direct play is disabled") from the Generic profile, so its direct
    /// decision said nothing about the file. Direct playback goes on whatever the decision says, as before.
    static let directPlayDirective = PlexProbeAPI.directPlayProfile(
        containers: ["mkv", "mp4", "mov", "m4v", "avi", "mpegts", "webm"],
        videoCodecs: ["h264", "hevc", "mpeg2video", "vc1", "vp9", "av1", "mpeg4"],
        audioCodecs: ["aac", "ac3", "eac3", "truehd", "dca", "flac", "mp3", "opus", "pcm"])

    /// Step 4.1b: the request's `X-Plex-Client-Profile-Extra` directives with this variant's: `hlsTarget` puts the HLS
    /// target first (`audioCodecs`: the request's own, else `hlsAudioCodecs`), and for a direct decision the
    /// direct-play profile after it.
    func profileExtra(_ extra: [String], kind: Kind, audioCodecs: [String] = hlsAudioCodecs) -> [String] {
        guard has(.hlsTarget) else { return extra }
        return [Self.hlsTargetDirective(audioCodecs: audioCodecs)] + (kind == .direct ? [Self.directPlayDirective] : [])
            + extra
    }

    /// Sets `components`' query to `items` (after `queryItems`); with `encodedPath`, the `path` value's slashes are
    /// percent-encoded (URLComponents leaves them as they are in a query). Step 4.1b: with `hlsTarget`, `profileExtra`
    /// (already through `profileExtra(_:)`) is appended as the `X-Plex-Client-Profile-Extra` parameter, joined with `+`
    /// and then percent-encoded (`uriComponentAllowed`); without it, `profileExtraHeader` carries it as before.
    func setQuery(_ items: [URLQueryItem], on components: inout URLComponents, kind: Kind, profileExtra: [String] = []) {
        components.queryItems = queryItems(items, kind: kind)
        guard var encoded = components.percentEncodedQueryItems else { return }
        if has(.encodedPath) {
            for index in encoded.indices where encoded[index].name == "path" {
                encoded[index].value = encoded[index].value?.removingPercentEncoding?
                    .addingPercentEncoding(withAllowedCharacters: .alphanumerics)
            }
        }
        if has(.hlsTarget), !profileExtra.isEmpty {
            encoded.append(URLQueryItem(name: Self.profileExtraName, value: profileExtra.joined(separator: "+")
                .addingPercentEncoding(withAllowedCharacters: Self.uriComponentAllowed)))
        }
        if has(.encodedPath) || (has(.hlsTarget) && !profileExtra.isEmpty) { components.percentEncodedQueryItems = encoded }
    }

    /// The `X-Plex-Client-Profile-Extra` header for `profileExtra` (after `profileExtra(_:)`): nil when it's empty or
    /// goes in the query (`hlsTarget`).
    func profileExtraHeader(_ profileExtra: [String]) -> String? {
        has(.hlsTarget) || profileExtra.isEmpty ? nil : profileExtra.joined(separator: "+")
    }
}

/// M17 step 4.1a: the decision check. `firstSuccess` (the session's first decision, automatic): the variants in
/// `checkOrder`, stopping at the first that can transcode. `all` (the tools menu's Decision Check): every variant, for
/// the table. Logs names, status codes and decision code numbers only (and a non-2xx body's length, kind and root
/// element, `bodySummary`).
///
/// Step 4.1b: an HTTP 2xx isn't a success. The user's run (2026-12-09) got 200 with general 2000, direct play 3000 and
/// transcode 4005 ("No conversion profile found for protocol hls"), no parts. So each variant now asks the
/// **transcode** decision (the 1080p row's request, `PlexProbeTranscode.decisionRequest`: still a GET, no
/// `start.m3u8`, no session started; L17), and the winner is the first whose codes say a conversion is available
/// (`canTranscode`). `accepted`, the first 2xx, is kept for direct decisions when nothing can transcode.
nonisolated enum PlexProbeDecisionCheck {
    static let fileName = "decision-check.json"
    /// `decision-check.json`'s layout (2: step 4.1b's codes per row and `accepted`; 4.1a's file had no version).
    static let reportVersion = 2
    /// Step 4.1b: the transcode decision each variant asks (the 1080p row's: the user's first transcode row).
    static let request = PlexProbeTranscode.Request.video1080p8M

    /// `<support folder>/probe/decision-check.json`, beside `results.jsonl`.
    static var defaultURL: URL {
        PlexProbeResults.defaultURL.deletingLastPathComponent().appending(path: fileName)
    }

    enum Mode: String, Codable, Sendable {
        case firstSuccess = "first-success"
        case all
    }

    /// One variant tried: its name, the HTTP status (0: no answer) and, for a 2xx with a decision, its code numbers.
    struct Row: Codable, Equatable, Sendable {
        var variant: String
        var status: Int
        var generalCode: Int?
        var transcodeCode: Int?
        var directPlayCode: Int?

        init(variant: String, status: Int, generalCode: Int? = nil, transcodeCode: Int? = nil,
             directPlayCode: Int? = nil) {
            self.variant = variant
            self.status = status
            self.generalCode = generalCode
            self.transcodeCode = transcodeCode
            self.directPlayCode = directPlayCode
        }

        /// A 2xx whose codes say a conversion is available.
        var canTranscode: Bool {
            isSuccess(status) && PlexProbeDecisionCheck.canTranscode(general: generalCode, transcode: transcodeCode)
        }
    }

    /// `decision-check.json`: variant names, status codes and decision code numbers only.
    struct Report: Codable, Equatable, Sendable {
        var version: Int = PlexProbeDecisionCheck.reportVersion
        var date: Date
        var mode: Mode
        var rows: [Row]
        /// The first variant whose decision can transcode; nil: none.
        var winner: String?
        /// The first variant answered 2xx (whatever it decided); nil: none.
        var accepted: String?
    }

    /// The check's result.
    struct Outcome: Sendable {
        var report: Report
        /// The first variant that can transcode.
        var winner: PlexProbeDecisionVariant?
        /// The first variant answered 2xx.
        var accepted: PlexProbeDecisionVariant?
        /// 401 stopped the check (the token was refused; no other variant can help).
        var unauthorized: Bool
    }

    static func isSuccess(_ status: Int) -> Bool { (200..<300).contains(status) }

    /// Step 4.1b: whether a decision's codes say the server will convert. Codes as Plex Media Server reports them
    /// (seen in Plex forum logs and the user's own run; Plex publishes no list): 1000 direct play OK, 1001 "Direct
    /// play not available; Conversion OK." (general and transcode alike), 2000 "Neither direct play nor conversion
    /// is available.", 3000 "App cannot direct play this item. Direct play is disabled.", 4005 "Cannot convert this
    /// item. No conversion profile found for protocol hls." (the user's run). The rule: no general code of 2000 or
    /// more, and a transcode code in the 1xxx range (else, without a transcode code, general 1001). **Unverified:**
    /// that every 1xxx transcode code means a conversion (only 1001 has been seen), and the meaning of other 4xxx
    /// codes; a real "can transcode" answer from the user's server settles it.
    static func canTranscode(general: Int?, transcode: Int?) -> Bool {
        if let general, general >= 2000 { return false }
        if let transcode { return (1000..<2000).contains(transcode) }
        return general == 1001
    }

    static func canTranscode(_ decision: PlexProbeModels.Decision) -> Bool {
        canTranscode(general: decision.generalDecisionCode, transcode: decision.transcodeDecisionCode)
    }

    /// Sends the variants in `checkOrder`. `send` returns the body and status, or throws (no answer: status 0). Stops
    /// at the first that can transcode in `firstSuccess` mode, at a 401 in either mode, and on cancellation (throws
    /// `CancellationError`). `log` gets each line (names, statuses, code numbers, a non-2xx body's `bodySummary`).
    static func run(mode: Mode, date: Date,
                    send: (PlexProbeDecisionVariant) async throws -> (Data, Int),
                    log: (String) -> Void) async throws -> Outcome {
        var rows: [Row] = []
        var winner: PlexProbeDecisionVariant?
        var accepted: PlexProbeDecisionVariant?
        var unauthorized = false
        for variant in PlexProbeDecisionVariant.checkOrder {
            try Task.checkCancellation()
            var status = 0
            var body = Data()
            do {
                (body, status) = try await send(variant)
            } catch {
                try Task.checkCancellation()
                status = 0
            }
            var row = Row(variant: variant.name, status: status)
            if isSuccess(status), let decision = try? PlexProbeAPI.decodeDecision(body) {
                row.generalCode = decision.generalDecisionCode
                row.transcodeCode = decision.transcodeDecisionCode
                row.directPlayCode = decision.directPlayDecisionCode
            }
            rows.append(row)
            log("Probe: decision check \(variant.name): \(status)\(codesText(row))")
            if !isSuccess(status), status != 0 { log("Probe: decision check \(variant.name) body: \(bodySummary(body))") }
            if isSuccess(status), accepted == nil { accepted = variant }
            if row.canTranscode, winner == nil {
                winner = variant
                if mode == .firstSuccess { break }
            }
            if status == 401 {
                unauthorized = true
                break
            }
        }
        log(winner.map { "Probe: transcodes use \($0.name)" }
            ?? "Probe: decision check: no variant can transcode; decisions use \((accepted ?? .baseline).name)")
        return Outcome(report: Report(date: date, mode: mode, rows: rows, winner: winner?.name, accepted: accepted?.name),
                       winner: winner, accepted: accepted, unauthorized: unauthorized)
    }

    /// ", general 2000, transcode 4005, direct play 3000[, can transcode]" (numbers and fixed words only); "" when
    /// the row has no decision.
    static func codesText(_ row: Row) -> String {
        var parts: [String] = []
        if let code = row.generalCode { parts.append("general \(code)") }
        if let code = row.transcodeCode { parts.append("transcode \(code)") }
        if let code = row.directPlayCode { parts.append("direct play \(code)") }
        if row.canTranscode { parts.append("can transcode") }
        return parts.isEmpty ? "" : ", " + parts.joined(separator: ", ")
    }

    /// The body kinds `bodySummary` may name (a fixed vocabulary, never text from the body).
    enum BodyKind: String, Sendable { case empty, json, html, xml, other }
    /// The root elements `bodySummary` may name; any other is "other".
    static let knownRoots = ["Response", "html", "MediaContainer"]

    /// Security review M1 (step 4.1a): all the log may say about a non-2xx body. No text from the body reaches a log
    /// line or a file: only its length, its kind sniffed from the first bytes (`BodyKind`), and its root element's name
    /// when that is one of `knownRoots` (else "other"). "384 bytes, xml, root Response". The kind is sniffed rather than
    /// read from Content-Type because `PlexNetwork` (shared with production) returns only the body and the status.
    static func bodySummary(_ body: Data) -> String {
        let length = "\(body.count) bytes"
        // The first 512 bytes are enough for a declaration, a doctype and the root's name.
        var text = Substring(String(decoding: body.prefix(512), as: UTF8.self))
        text = text.drop { $0.isWhitespace || $0 == "\u{FEFF}" }
        guard let first = text.first else { return "\(length), \(BodyKind.empty.rawValue)" }
        if first == "{" || first == "[" { return "\(length), \(BodyKind.json.rawValue)" }
        guard first == "<" else { return "\(length), \(BodyKind.other.rawValue)" }
        // Skip `<?…?>`, `<!…>` (doctype, comments) to the first element.
        while text.hasPrefix("<?") || text.hasPrefix("<!") {
            guard let close = text.firstIndex(of: ">") else { return "\(length), \(BodyKind.other.rawValue)" }
            text = text[text.index(after: close)...].drop { $0.isWhitespace }
        }
        guard text.hasPrefix("<") else { return "\(length), \(BodyKind.other.rawValue)" }
        let name = String(text.dropFirst().prefix { $0.isLetter || $0.isNumber || $0 == "_" || $0 == "-" || $0 == ":" })
        let root = knownRoots.first { $0.caseInsensitiveCompare(name) == .orderedSame } ?? "other"
        let kind: BodyKind = root == "html" ? .html : .xml
        return "\(length), \(kind.rawValue), root \(root)"
    }

    // MARK: The file

    static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    /// Replaces `decision-check.json` (the folder 0700, the file 0600; a link in its place is replaced, never followed).
    static func save(_ report: Report, to url: URL) throws {
        let data = try encoder().encode(report)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
        try PlexProbeImages.writePrivateFile(data, to: url)
    }

    static func read(from url: URL) -> Report? {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? Data(contentsOf: url)).flatMap { try? decoder.decode(Report.self, from: $0) }
    }
}
#endif
