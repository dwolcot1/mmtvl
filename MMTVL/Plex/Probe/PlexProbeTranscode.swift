#if MMTVL_DEV || DEBUG
import Foundation

/// M17 step 2.4 (L17): the transcode check. Three canned requests on the selected file, each asking the server's
/// universal transcoder for HLS: the decision (GET, shown per stream with its reason text), then `start.m3u8`, then the
/// session's media playlist through the probe player. Once `start.m3u8` has been asked for, the session is stopped
/// (`stopRequest`) on every exit of that playback: its end, Back, Home or the probe closing, another file or request,
/// any failure (the server's, the playlist check's, mpv's), power-off, and MMTVL quitting (sent and waited for, again
/// after a start that was still in flight). Pure: requests, the playlist check and mpv's load command.
///
/// The token: in the `X-Plex-Token` header of the app's requests (redirects refused, `PlexProbeNetwork`), and for mpv
/// only as the load's per-file `http-header-fields`. HLS needs mpv's nested opens, so these loads alone turn
/// `access-references` on. The origin rule: before mpv gets anything, the app fetches the master playlist and the
/// media playlist itself and refuses (stopping the session) unless every URI in both resolves to the server's own
/// https scheme, host and port. mpv then loads the checked media playlist's URL with FFmpeg's HLS demuxer only
/// (`demuxer=lavf`, `demuxer-lavf-format=hls`), which fetches the segments it names with the header and
/// `max_redirects=0` (mpv propagates the load's options to its nested opens). Without the forced demuxer, a failed lavf
/// open made mpv fall back to its own playlist parser, whose entries load as new files without the per-file options
/// (no header, redirects followed, no origin check); measured on loopback, `PlexProbeTranscodeLoopbackTests`. Forced,
/// a failed open ends the file. Playlists with a control character other than CR, LF and tab, or a `URI=` attribute
/// that isn't quoted, are refused. **Not checked:** what mpv's own fetch of the media playlist returns, and any later reload of it (a live or event playlist): if the server named another origin only then, FFmpeg
/// would send the header there. The server is the user's own; the check is against a playlist that names elsewhere.
///
/// **Unverified against a real server** (developer.plex.tv's page didn't reach the Transcoder section, 2026-12-05):
/// `start.m3u8`'s and `stop`'s paths and parameters (as Plex Web sends them), the master playlist's form, and how the
/// server reads each `X-Plex-Client-Profile-Extra` directive (the directive grammar is the spec's).
nonisolated enum PlexProbeTranscode {
    enum Request: String, CaseIterable, Sendable {
        /// (1) Video capped at 1080p, 8 Mb/s: does the server tone-map HDR?
        case video1080p8M = "transcode-1080p-8M"
        /// (2) Audio limited to 6 channels of AC-3.
        case audio6chAC3 = "transcode-ac3-6ch"
        /// (3) A profile that can't take the file's container.
        case refusesContainer = "transcode-no-container"

        var title: String {
            switch self {
            case .video1080p8M: "Transcode: 1080p, 8 Mb/s"
            case .audio6chAC3: "Transcode: AC-3, 6 Channels"
            case .refusesContainer: "Transcode: Container Refused"
            }
        }
    }

    static let maxVideoBitrate = 8000
    /// Step 4.1a: the spec's range is 0–99 (100 was sent before).
    static let videoQuality = 99
    /// The media playlist may not exist the moment `start.m3u8` answers: asked again this often, this far apart.
    static let playlistAttempts = 5
    static let playlistRetryDelay: Duration = .seconds(1)

    /// A session id: 32 lowercase hex characters.
    static func makeSessionID() -> String {
        UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
    }

    /// Only ids `makeSessionID` could make go into a query.
    static func isSessionID(_ id: String) -> Bool {
        id.count == 32 && id.allSatisfy { ("0"..."9").contains($0) || ("a"..."f").contains($0) }
    }

    /// The `X-Plex-Client-Profile-Extra` directives (the spec's grammar, joined with `+`). `container`: the file's.
    static func profileExtra(_ request: Request, container: String?) -> [String] {
        switch request {
        case .video1080p8M:
            return [
                "add-limitation(scope=videoCodec&scopeName=*&type=upperBound&name=video.height&value=1080)",
                "add-limitation(scope=videoCodec&scopeName=*&type=upperBound&name=video.bitrate&value=\(maxVideoBitrate))",
            ]
        case .audio6chAC3:
            return [
                // Step 4.1a: the spec's example names the video codec too; one codec, so no comma needs escaping.
                "add-transcode-target-codec(type=videoProfile&context=streaming&protocol=hls&videoCodec=h264&audioCodec=ac3)",
                "add-limitation(scope=videoAudioCodec&scopeName=*&type=upperBound&name=audio.channels&value=6&isRequired=true)",
            ]
        case .refusesContainer:
            let name = (container ?? "").filter { $0.isLetter || $0.isNumber }
            return ["add-limitation(scope=videoContainer&scopeName=*&type=notMatch&name=media.container&value=\(name.isEmpty ? "mkv" : name)&isRequired=true)"]
        }
    }

    /// Step 4.1b: the HLS target's audio codecs for a request: the AC-3 row asks for AC-3 only (its
    /// `add-transcode-target-codec` directive names the same), the others for any of `hlsAudioCodecs`.
    static func hlsAudioCodecs(_ request: Request) -> [String] {
        request == .audio6chAC3 ? ["ac3"] : PlexProbeDecisionVariant.hlsAudioCodecs
    }

    /// The query of the decision and of `start.m3u8` (the same, so the start does what the decision said).
    static func queryItems(_ request: Request, ratingKey: String, mediaIndex: Int, session: String) -> [URLQueryItem] {
        var items = [
            URLQueryItem(name: "path", value: "/library/metadata/\(ratingKey)"),
            URLQueryItem(name: "mediaIndex", value: "\(mediaIndex)"),
            URLQueryItem(name: "partIndex", value: "0"),
            URLQueryItem(name: "protocol", value: "hls"),
            URLQueryItem(name: "fastSeek", value: "1"),
            URLQueryItem(name: "location", value: "lan"),
            URLQueryItem(name: "subtitles", value: "none"),
            URLQueryItem(name: "session", value: session),
            URLQueryItem(name: "directPlay", value: "0"),
            URLQueryItem(name: "directStream", value: "1"),
        ]
        switch request {
        case .video1080p8M:
            items += [URLQueryItem(name: "directStreamAudio", value: "1"),
                      URLQueryItem(name: "videoResolution", value: "1920x1080"),
                      URLQueryItem(name: "maxVideoBitrate", value: "\(maxVideoBitrate)"),
                      URLQueryItem(name: "videoQuality", value: "\(videoQuality)")]
        case .audio6chAC3:
            items += [URLQueryItem(name: "directStreamAudio", value: "0")]
        case .refusesContainer:
            items += [URLQueryItem(name: "directStreamAudio", value: "1")]
        }
        return items
    }

    /// `GET /video/:/transcode/universal/decision` for a request. nil for a rating key or session that isn't plain.
    /// Step 4.1a: `variant`'s tweaks on top (`baseline`: as before); the session's later requests take the same.
    static func decisionRequest(server: URL, token: String, _ client: PlexAPI.ClientInfo, _ request: Request,
                                ratingKey: String, mediaIndex: Int, container: String?, session: String,
                                variant: PlexProbeDecisionVariant = .baseline) -> URLRequest? {
        transcoderRequest("decision", server: server, token: token, client, request, ratingKey: ratingKey,
                          mediaIndex: mediaIndex, container: container, session: session, variant: variant)
    }

    /// `GET /video/:/transcode/universal/start.m3u8`: starts the session; the answer is the master playlist.
    static func startRequest(server: URL, token: String, _ client: PlexAPI.ClientInfo, _ request: Request,
                             ratingKey: String, mediaIndex: Int, container: String?, session: String,
                             variant: PlexProbeDecisionVariant = .baseline) -> URLRequest? {
        transcoderRequest("start.m3u8", server: server, token: token, client, request, ratingKey: ratingKey,
                          mediaIndex: mediaIndex, container: container, session: session, variant: variant)
    }

    /// `GET /video/:/transcode/universal/stop?session=…` (L17: the probe's one exception to read-only).
    /// nil for a session `makeSessionID` couldn't have made, or a server that isn't https (security low: the token
    /// never travels unencrypted).
    static func stopRequest(server: URL, token: String, _ client: PlexAPI.ClientInfo, session: String,
                            variant: PlexProbeDecisionVariant = .baseline) -> URLRequest? {
        guard isSessionID(session), server.scheme?.lowercased() == "https" else { return nil }
        var components = URLComponents(url: server.appending(path: "video/:/transcode/universal/stop"),
                                       resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "session", value: session)]
        var request = base(components.url!, token: token, client)
        request.timeoutInterval = 5
        request.setValue(session, forHTTPHeaderField: "X-Plex-Session-Identifier")
        variant.applyHeaders(to: &request)
        return request
    }

    /// A playlist GET on the server (the media playlist), token in the header.
    static func playlistRequest(_ url: URL, token: String, _ client: PlexAPI.ClientInfo,
                                variant: PlexProbeDecisionVariant = .baseline) -> URLRequest {
        var request = base(url, token: token, client)
        request.setValue(nil, forHTTPHeaderField: "Accept")
        variant.applyHeaders(to: &request)
        return request
    }

    private static func transcoderRequest(_ endpoint: String, server: URL, token: String, _ client: PlexAPI.ClientInfo,
                                          _ request: Request, ratingKey: String, mediaIndex: Int, container: String?,
                                          session: String, variant: PlexProbeDecisionVariant) -> URLRequest? {
        guard PlexProbeAPI.isPlainKey(ratingKey), isSessionID(session), mediaIndex >= 0 else { return nil }
        var components = URLComponents(url: server.appending(path: "video/:/transcode/universal")
            .appending(path: endpoint), resolvingAgainstBaseURL: false)!
        // Step 4.1b: with `hlsTarget`, the HLS target leads the request's directives and the whole extra goes in the
        // query, the same on the decision and on `start.m3u8`.
        let extra = variant.profileExtra(profileExtra(request, container: container), kind: .transcode,
                                         audioCodecs: hlsAudioCodecs(request))
        variant.setQuery(queryItems(request, ratingKey: ratingKey, mediaIndex: mediaIndex, session: session),
                         on: &components, kind: .transcode, profileExtra: extra)
        var urlRequest = base(components.url!, token: token, client)
        variant.applyHeaders(to: &urlRequest)
        if let header = variant.profileExtraHeader(extra) {
            urlRequest.setValue(header, forHTTPHeaderField: PlexProbeDecisionVariant.profileExtraName)
        }
        urlRequest.setValue(session, forHTTPHeaderField: "X-Plex-Session-Identifier")
        if endpoint != "decision" { urlRequest.setValue(nil, forHTTPHeaderField: "Accept") }
        return urlRequest
    }

    private static func base(_ url: URL, token: String, _ client: PlexAPI.ClientInfo) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = PlexProbeAPI.requestTimeout
        for (name, value) in PlexAPI.headers(client, token: token) { request.setValue(value, forHTTPHeaderField: name) }
        return request
    }

    // MARK: The decision, per stream

    /// "Decision: transcode · video hevc → h264 transcode · audio truehd → ac3 transcode · Direct play not available".
    static func summary(_ decision: PlexProbeModels.Decision) -> String {
        var parts: [String] = []
        if let part = decision.partDecisions.first, !part.isEmpty { parts.append("Decision: \(part)") }
        for stream in decision.streamDecisions {
            let kind = switch stream.streamType { case 1: "video"; case 2: "audio"; case 3: "subtitles"; default: "stream" }
            parts.append("\(kind) \(stream.codec ?? "?") \(stream.decision ?? "?")")
        }
        for text in [decision.transcodeDecisionText, decision.directPlayDecisionText, decision.generalDecisionText] {
            if let text, !text.isEmpty, !parts.contains(text) { parts.append(text) }
        }
        return parts.isEmpty ? "No decision in the answer" : parts.joined(separator: " · ")
    }

    // MARK: Playlists and the origin rule

    enum PlaylistError: Error, Equatable {
        case notAPlaylist
        /// NUL or another control character than CR, LF and tab (FFmpeg ends a line at NUL; Swift's split doesn't).
        case controlCharacter
        /// A URI that resolves to another scheme, host or port than the server's (or isn't https).
        case otherOrigin
        case noMediaPlaylist
    }

    /// A URI attribute this check can't read (unquoted, or with no closing quote): `checkedURIs` refuses the playlist.
    static let unreadableURI = "\u{0}unreadable"

    /// Every URI a playlist names: its non-comment lines and every `URI=` attribute of its tags. FFmpeg also reads an
    /// unquoted value, so a `URI=` not followed by `"` (or never closed) is returned as `unreadableURI`.
    static func uris(in text: String) -> [String] {
        var result: [String] = []
        for raw in text.split(whereSeparator: \.isNewline) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty { continue }
            if line.hasPrefix("#") {
                var rest = Substring(line)
                while let range = rest.range(of: "URI=", options: .caseInsensitive) {
                    let after = rest[range.upperBound...]
                    guard after.first == "\"" else {
                        result.append(unreadableURI)
                        break
                    }
                    let value = after.dropFirst()
                    guard let end = value.firstIndex(of: "\"") else {
                        result.append(unreadableURI)
                        break
                    }
                    result.append(String(value[..<end]))
                    rest = value[value.index(after: end)...]
                }
            } else {
                result.append(line)
            }
        }
        return result
    }

    /// The server's own origin: https, the same host (any case) and the same port (443 when not written).
    static func isServersOrigin(_ url: URL, server: URL) -> Bool {
        func port(_ url: URL) -> Int? { url.port ?? (url.scheme?.lowercased() == "https" ? 443 : nil) }
        guard url.scheme?.lowercased() == "https", server.scheme?.lowercased() == "https",
              let host = url.host(percentEncoded: false)?.lowercased(),
              host == server.host(percentEncoded: false)?.lowercased(),
              url.user == nil, url.password == nil, port(url) == port(server) else { return false }
        return true
    }

    /// Resolves every URI of a playlist against the URL it came from; throws unless all are on the server's origin.
    static func checkedURIs(in text: String, base: URL, server: URL) throws -> [URL] {
        guard text.hasPrefix("#EXTM3U") || text.hasPrefix("\u{FEFF}#EXTM3U") else { throw PlaylistError.notAPlaylist }
        guard !text.unicodeScalars.contains(where: { $0.properties.generalCategory == .control && !"\r\n\t".unicodeScalars.contains($0) })
        else { throw PlaylistError.controlCharacter }
        var urls: [URL] = []
        for uri in uris(in: text) {
            guard uri != unreadableURI, !uri.contains("\\"), let url = URL(string: uri, relativeTo: base)?.absoluteURL,
                  isServersOrigin(url, server: server) else { throw PlaylistError.otherOrigin }
            urls.append(url)
        }
        return urls
    }

    /// A master playlist's first variant (`#EXT-X-STREAM-INF`'s next line); a media playlist (`#EXTINF`) is itself.
    static func mediaPlaylistURL(master text: String, base: URL, server: URL) throws -> URL {
        let uris = try checkedURIs(in: text, base: base, server: server)
        if text.contains("#EXTINF") { return base }
        let lines = text.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
        guard let index = lines.firstIndex(where: { $0.hasPrefix("#EXT-X-STREAM-INF") }),
              let next = lines[(index + 1)...].first(where: { !$0.isEmpty && !$0.hasPrefix("#") }),
              let url = URL(string: next, relativeTo: base)?.absoluteURL, uris.contains(url)
        else { throw PlaylistError.noMediaPlaylist }
        return url
    }

    /// mpv's `loadfile` for the checked media playlist: as a part's (L15: the token as this file's header,
    /// `max_redirects=0`) but with `access-references=yes`, which HLS needs, and FFmpeg's HLS demuxer forced, so a
    /// failed open ends the file instead of falling back to mpv's own playlist parser (see the type's note). https only; nil for a bad token.
    static func loadCommand(url: URL, token: String, startSeconds: Double? = nil) -> [String]? {
        guard url.scheme?.lowercased() == "https",
              let options = loadOptions(token: token, startSeconds: startSeconds) else { return nil }
        return ["loadfile", url.absoluteString, "replace", "-1", options]
    }

    /// The per-file options of `loadCommand`. nil for a token `PlexProbeOptions.isUsableToken` refuses.
    static func loadOptions(token: String, startSeconds: Double? = nil) -> String? {
        guard PlexProbeOptions.isUsableToken(token) else { return nil }
        let header = "X-Plex-Token: \(token)"
        return ([
            "http-header-fields=%\(header.utf8.count)%\(header)",
            "stream-lavf-o=max_redirects=0",
            "access-references=yes",
            "demuxer=lavf",
            "demuxer-lavf-format=hls",
        ] + PlexProbeOptions.startOptions(percent: nil, seconds: startSeconds)).joined(separator: ",")
    }
}
#endif
