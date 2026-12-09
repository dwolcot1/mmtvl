#if MMTVL_DEV || DEBUG
import Foundation

/// M17 step 4.1a: one way of asking `/video/:/transcode/universal/decision`. The dry run (2026-12-09) got 400 to every
/// decision, direct and transcode alike, while the same headers worked for sections, metadata and posters. The cause
/// isn't known, so each candidate is one change to the request (header or query), and the probe tries them itself
/// (`PlexProbeDecisionCheck`). `baseline` changes nothing: its requests are the ones the probe sent before, byte for
/// byte. Header tweaks apply to every request of a transcode session (decision, `start.m3u8`, playlists, stop), so the
/// server sees one client throughout; query tweaks to the decision and `start.m3u8`. `PlexAPI.headers` is unchanged
/// for every other caller.
nonisolated struct PlexProbeDecisionVariant: Hashable, Sendable {
    /// In the order the check tries them (most likely first).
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
    }

    /// Which request a variant is applied to: `subtitlesAuto` differs.
    enum Kind: Sendable { case direct, transcode }

    static let plainDeviceName = "Mac"
    static let mediaBufferSize = "50000"

    /// In `Tweak.allCases` order, no repeats.
    let tweaks: [Tweak]

    init(_ tweaks: [Tweak]) {
        self.tweaks = Tweak.allCases.filter(tweaks.contains)
    }

    static let baseline = PlexProbeDecisionVariant([])
    static let combined = PlexProbeDecisionVariant(Tweak.allCases)
    /// The check's order: the baseline, each tweak alone, then all of them together.
    static let checkOrder: [PlexProbeDecisionVariant] = [.baseline] + Tweak.allCases.map { PlexProbeDecisionVariant([$0]) }
        + [.combined]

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

    /// Sets `components`' query to `items` (after `queryItems`); with `encodedPath`, the `path` value's slashes are
    /// percent-encoded (URLComponents leaves them as they are in a query).
    func setQuery(_ items: [URLQueryItem], on components: inout URLComponents, kind: Kind) {
        components.queryItems = queryItems(items, kind: kind)
        guard has(.encodedPath), var encoded = components.percentEncodedQueryItems else { return }
        for index in encoded.indices where encoded[index].name == "path" {
            encoded[index].value = encoded[index].value?.removingPercentEncoding?
                .addingPercentEncoding(withAllowedCharacters: .alphanumerics)
        }
        components.percentEncodedQueryItems = encoded
    }
}

/// M17 step 4.1a: the decision check. GETs of the direct decision only (L17: no session). `firstSuccess` (the session's
/// first decision, automatic): the baseline, then each candidate in `checkOrder`, stopping at the first 2xx (at most
/// 8 requests). `all` (the tools menu's Decision Check): every variant, for the table. The winner is the first 2xx in
/// `checkOrder`; the model keeps it for the app run (never persisted), and later decisions, direct and transcode, use
/// it. Logs names and status codes only (and a non-2xx body's length, kind and root element, `bodySummary`).
nonisolated enum PlexProbeDecisionCheck {
    static let fileName = "decision-check.json"

    /// `<support folder>/probe/decision-check.json`, beside `results.jsonl`.
    static var defaultURL: URL {
        PlexProbeResults.defaultURL.deletingLastPathComponent().appending(path: fileName)
    }

    enum Mode: String, Codable, Sendable {
        case firstSuccess = "first-success"
        case all
    }

    /// One variant tried: its name and the HTTP status (0: no answer).
    struct Row: Codable, Equatable, Sendable {
        var variant: String
        var status: Int
    }

    /// `decision-check.json`: variant names and status codes only.
    struct Report: Codable, Equatable, Sendable {
        var date: Date
        var mode: Mode
        var rows: [Row]
        /// The first variant answered 2xx; nil: none.
        var winner: String?
    }

    /// The check's result: the report, the winning variant and its answer's body (the decision to show).
    struct Outcome: Sendable {
        var report: Report
        var winner: PlexProbeDecisionVariant?
        var winnerBody: Data?
        /// 401 stopped the check (the token was refused; no other variant can help).
        var unauthorized: Bool
    }

    static func isSuccess(_ status: Int) -> Bool { (200..<300).contains(status) }

    /// Sends the variants in `checkOrder`. `send` returns the body and status, or throws (no answer: status 0). Stops at
    /// the first 2xx in `firstSuccess` mode, at a 401 in either mode, and on cancellation (throws `CancellationError`).
    /// `log` gets each line (names, statuses, a non-2xx body's `bodySummary`).
    static func run(mode: Mode, date: Date,
                    send: (PlexProbeDecisionVariant) async throws -> (Data, Int),
                    log: (String) -> Void) async throws -> Outcome {
        var rows: [Row] = []
        var winner: PlexProbeDecisionVariant?
        var winnerBody: Data?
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
            rows.append(Row(variant: variant.name, status: status))
            log("Probe: decision check \(variant.name): \(status)")
            if !isSuccess(status), status != 0 { log("Probe: decision check \(variant.name) body: \(bodySummary(body))") }
            if isSuccess(status), winner == nil {
                winner = variant
                winnerBody = body
                if mode == .firstSuccess { break }
            }
            if status == 401 {
                unauthorized = true
                break
            }
        }
        log(winner.map { "Probe: decisions use \($0.name)" } ?? "Probe: decision check: no variant worked")
        return Outcome(report: Report(date: date, mode: mode, rows: rows, winner: winner?.name), winner: winner,
                       winnerBody: winnerBody, unauthorized: unauthorized)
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
