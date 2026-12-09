#if MMTVL_DEV || DEBUG
import Foundation

/// M17 step 2.1 (L11, L17, findings F): the probe's Plex Media Server requests and their decoders. Pure, like
/// `PlexAPI`; the catalog and the probe send the requests through `PlexNetwork`. GETs only (L17). The token goes in
/// the `X-Plex-Token` header, never in a URL. Never log a token, a title, a file name or a full URL.
nonisolated enum PlexProbeAPI {
    /// L18: a section's items are read 200 at a time.
    static let pageSize = 200
    static let requestTimeout: TimeInterval = 20

    /// Plex's `type` for a section listing (findings F).
    enum ItemType: Int, Sendable {
        case movie = 1
        case episode = 4

        /// Movie libraries list movies, show libraries their episodes; other libraries aren't scanned.
        init?(sectionType: String?) {
            switch sectionType {
            case "movie": self = .movie
            case "show": self = .episode
            default: return nil
            }
        }
    }

    // MARK: Requests

    /// `GET /library/sections`.
    static func sectionsRequest(server: URL, token: String, _ client: PlexAPI.ClientInfo) -> URLRequest {
        request(server.appending(path: "library/sections"), token: token, client)
    }

    /// Section and rating keys come from the server and go into a path: only plain digits (at most 20) are used.
    static func isPlainKey(_ key: String) -> Bool {
        !key.isEmpty && key.count <= 20 && key.allSatisfy { ("0"..."9").contains($0) }
    }

    /// `GET /library/sections/{key}/all?type=…`, one page, paged by the `X-Plex-Container-*` headers. nil for a key
    /// that isn't plain digits.
    static func sectionItemsRequest(server: URL, token: String, _ client: PlexAPI.ClientInfo, sectionKey: String,
                                    type: ItemType, start: Int, size: Int = pageSize) -> URLRequest? {
        guard isPlainKey(sectionKey) else { return nil }
        var components = URLComponents(url: server.appending(path: "library/sections")
            .appending(path: sectionKey).appending(path: "all"), resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "type", value: "\(type.rawValue)")]
        var request = request(components.url!, token: token, client)
        request.setValue("\(start)", forHTTPHeaderField: "X-Plex-Container-Start")
        request.setValue("\(size)", forHTTPHeaderField: "X-Plex-Container-Size")
        return request
    }

    /// `GET /library/metadata/{ratingKey}`: the Media → Part → Stream tree. nil for a key that isn't plain digits.
    static func metadataRequest(server: URL, token: String, _ client: PlexAPI.ClientInfo, ratingKey: String) -> URLRequest? {
        guard isPlainKey(ratingKey) else { return nil }
        return request(server.appending(path: "library/metadata").appending(path: ratingKey), token: token, client)
    }

    /// `GET /video/:/transcode/universal/decision` (findings F: asked before a part is played). `profileExtra`
    /// entries (e.g. `directPlayProfile(…)`) go in `X-Plex-Client-Profile-Extra`, joined with `+`. nil for a rating
    /// key that isn't plain digits. Step 4.1a: `variant`'s tweaks on top (`baseline`: the request as before).
    static func decisionRequest(server: URL, token: String, _ client: PlexAPI.ClientInfo, ratingKey: String,
                                mediaIndex: Int, partIndex: Int, directPlay: Bool = true, directStream: Bool = true,
                                protocol: String = "http", subtitles: String = "none",
                                profileExtra: [String] = [],
                                variant: PlexProbeDecisionVariant = .baseline) -> URLRequest? {
        guard isPlainKey(ratingKey) else { return nil }
        var components = URLComponents(url: server.appending(path: "video/:/transcode/universal/decision"),
                                       resolvingAgainstBaseURL: false)!
        let items = [
            URLQueryItem(name: "path", value: "/library/metadata/\(ratingKey)"),
            URLQueryItem(name: "mediaIndex", value: "\(mediaIndex)"),
            URLQueryItem(name: "partIndex", value: "\(partIndex)"),
            URLQueryItem(name: "directPlay", value: directPlay ? "1" : "0"),
            URLQueryItem(name: "directStream", value: directStream ? "1" : "0"),
            URLQueryItem(name: "protocol", value: `protocol`),
            URLQueryItem(name: "subtitles", value: subtitles),
        ]
        // Step 4.1b: `hlsTarget` adds its directives and moves the extra into the query.
        let extra = variant.profileExtra(profileExtra, kind: .direct)
        variant.setQuery(items, on: &components, kind: .direct, profileExtra: extra)
        var request = request(components.url!, token: token, client)
        variant.applyHeaders(to: &request)
        if let header = variant.profileExtraHeader(extra) {
            request.setValue(header, forHTTPHeaderField: PlexProbeDecisionVariant.profileExtraName)
        }
        return request
    }

    /// One `X-Plex-Client-Profile-Extra` entry: `add-direct-play-profile(type=videoProfile&container=…&…)`.
    /// Empty lists are left out. The form is the spec's (findings F); what the server accepts is step 2.3's to see.
    static func directPlayProfile(containers: [String], videoCodecs: [String] = [], audioCodecs: [String] = []) -> String {
        var fields = ["type=videoProfile"]
        if !containers.isEmpty { fields.append("container=\(containers.joined(separator: ","))") }
        if !videoCodecs.isEmpty { fields.append("videoCodec=\(videoCodecs.joined(separator: ","))") }
        if !audioCodecs.isEmpty { fields.append("audioCodec=\(audioCodecs.joined(separator: ","))") }
        return "add-direct-play-profile(\(fields.joined(separator: "&")))"
    }

    /// The direct-play URL of a Part's `key`, on the server's own origin. nil unless the key is a plain absolute path
    /// (`/library/parts/…`): a key naming another host (or `//host`) would send the token there.
    static func partURL(server: URL, key: String) -> URL? {
        guard key.hasPrefix("/"), !key.hasPrefix("//"), !key.contains("\\"),
              var components = URLComponents(url: server, resolvingAgainstBaseURL: false),
              let keyComponents = URLComponents(string: key), keyComponents.scheme == nil, keyComponents.host == nil
        else { return nil }
        let base = components.percentEncodedPath.hasSuffix("/")
            ? String(components.percentEncodedPath.dropLast()) : components.percentEncodedPath
        components.percentEncodedPath = base + keyComponents.percentEncodedPath
        components.percentEncodedQuery = keyComponents.percentEncodedQuery
        guard let url = components.url, url.host() == server.host(), url.scheme == server.scheme,
              url.port == server.port else { return nil }
        return url
    }

    /// `Range: bytes=0-1` on a part (findings F: the spec doesn't say parts take byte ranges). nil for a bad key.
    static func partRangeRequest(server: URL, token: String, _ client: PlexAPI.ClientInfo, partKey: String) -> URLRequest? {
        guard let url = partURL(server: server, key: partKey) else { return nil }
        var request = request(url, token: token, client)
        request.setValue("bytes=0-1", forHTTPHeaderField: "Range")
        // The body is a media file, not JSON.
        request.setValue(nil, forHTTPHeaderField: "Accept")
        return request
    }

    /// The range check passes only with `206 Partial Content` and exactly the 2 bytes asked for.
    static func rangeSupported(status: Int, body: Data) -> Bool {
        status == 206 && body.count == 2
    }

    private static func request(_ url: URL, token: String, _ client: PlexAPI.ClientInfo) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = requestTimeout
        for (name, value) in PlexAPI.headers(client, token: token) { request.setValue(value, forHTTPHeaderField: name) }
        return request
    }

    // MARK: Decoding

    private struct Envelope<Container: Decodable>: Decodable {
        var MediaContainer: Container
    }

    private struct SectionsContainer: Decodable {
        var directories: [PlexProbeModels.Section]
        init(from decoder: Decoder) throws {
            directories = try PlexProbeFields(decoder).array("Directory")
        }
    }

    private struct ItemsContainer: Decodable {
        var items: [PlexProbeModels.Item]
        var totalSize: Int?
        init(from decoder: Decoder) throws {
            let f = try PlexProbeFields(decoder)
            items = f.array("Metadata")
            totalSize = f.int("totalSize")
        }
    }

    private struct DecisionContainer: Decodable {
        var decision: PlexProbeModels.Decision
        init(from decoder: Decoder) throws {
            struct StreamDecision: Decodable {
                var value: PlexProbeModels.StreamDecision
                init(from decoder: Decoder) throws {
                    let f = try PlexProbeFields(decoder)
                    value = PlexProbeModels.StreamDecision(streamType: f.int("streamType"),
                                                           codec: f.string("codec")?.lowercased(),
                                                           decision: f.string("decision")?.lowercased())
                }
            }
            struct PartDecision: Decodable {
                var decision: String?
                var streams: [StreamDecision]
                init(from decoder: Decoder) throws {
                    let f = try PlexProbeFields(decoder)
                    decision = f.string("decision")
                    streams = f.array("Stream")
                }
            }
            struct MediaDecision: Decodable {
                var parts: [PartDecision]
                init(from decoder: Decoder) throws { parts = try PlexProbeFields(decoder).array("Part") }
            }
            struct ItemDecision: Decodable {
                var media: [MediaDecision]
                init(from decoder: Decoder) throws { media = try PlexProbeFields(decoder).array("Media") }
            }
            let f = try PlexProbeFields(decoder)
            let items: [ItemDecision] = f.array("Metadata")
            decision = PlexProbeModels.Decision(
                generalDecisionCode: f.int("generalDecisionCode"),
                generalDecisionText: f.string("generalDecisionText"),
                directPlayDecisionCode: f.int("directPlayDecisionCode"),
                directPlayDecisionText: f.string("directPlayDecisionText"),
                transcodeDecisionCode: f.int("transcodeDecisionCode"),
                transcodeDecisionText: f.string("transcodeDecisionText"),
                partDecisions: items.flatMap { $0.media.flatMap { $0.parts.map { $0.decision ?? "" } } },
                streamDecisions: items.flatMap { $0.media.flatMap { $0.parts.flatMap { $0.streams.map(\.value) } } }
                    .filter { $0.decision != nil }
            )
        }
    }

    /// Every library, in the server's order.
    static func decodeSections(_ data: Data) throws -> [PlexProbeModels.Section] {
        try JSONDecoder().decode(Envelope<SectionsContainer>.self, from: data).MediaContainer.directories
    }

    static func decodeItemPage(_ data: Data) throws -> PlexProbeModels.ItemPage {
        let container = try JSONDecoder().decode(Envelope<ItemsContainer>.self, from: data).MediaContainer
        return PlexProbeModels.ItemPage(items: container.items, totalSize: container.totalSize)
    }

    /// The metadata response's item (its first `Metadata`); nil when there is none.
    static func decodeMetadata(_ data: Data) throws -> PlexProbeModels.Item? {
        try JSONDecoder().decode(Envelope<ItemsContainer>.self, from: data).MediaContainer.items.first
    }

    static func decodeDecision(_ data: Data) throws -> PlexProbeModels.Decision {
        try JSONDecoder().decode(Envelope<DecisionContainer>.self, from: data).MediaContainer.decision
    }
}
#endif
