#if MMTVL_DEV || DEBUG
import Foundation

/// M17 L11, L18, findings F: the Plex Media Server's libraries, items and their Media → Part → Stream tree, as the
/// probe reads them. Every field is optional and decoded leniently: a number sent as a string (or the reverse), a
/// boolean sent as 0/1, or an element that isn't an object reads as nil or is skipped, never fails the response.
/// No file paths are kept (a Part's `file` isn't decoded). Dev and Debug builds only.
nonisolated enum PlexProbeModels {
    /// A library (`GET /library/sections`, `Directory`).
    struct Section: Decodable, Equatable, Sendable {
        var key: String?
        /// "movie", "show", "artist", "photo".
        var type: String?
        var title: String?

        init(key: String? = nil, type: String? = nil, title: String? = nil) {
            self.key = key
            self.type = type
            self.title = title
        }

        init(from decoder: Decoder) throws {
            let f = try PlexProbeFields(decoder)
            key = f.string("key")
            type = f.string("type")
            title = f.string("title")
        }
    }

    /// A movie or an episode (a section's items, or `GET /library/metadata/{id}`).
    struct Item: Decodable, Equatable, Sendable {
        var ratingKey: String?
        /// "movie", "episode".
        var type: String?
        var title: String?
        var grandparentTitle: String?
        var parentIndex: Int?
        var index: Int?
        var year: Int?
        var duration: Int?
        var media: [Media]

        init(ratingKey: String? = nil, type: String? = nil, title: String? = nil, grandparentTitle: String? = nil,
             parentIndex: Int? = nil, index: Int? = nil, year: Int? = nil, duration: Int? = nil, media: [Media] = []) {
            self.ratingKey = ratingKey
            self.type = type
            self.title = title
            self.grandparentTitle = grandparentTitle
            self.parentIndex = parentIndex
            self.index = index
            self.year = year
            self.duration = duration
            self.media = media
        }

        init(from decoder: Decoder) throws {
            let f = try PlexProbeFields(decoder)
            ratingKey = f.string("ratingKey")
            type = f.string("type")
            title = f.string("title")
            grandparentTitle = f.string("grandparentTitle")
            parentIndex = f.int("parentIndex")
            index = f.int("index")
            year = f.int("year")
            duration = f.int("duration")
            media = f.array("Media")
        }

        /// What the probe shows on screen ("Show S1 E2 · Title" for an episode). Never logged (L15).
        var displayTitle: String {
            guard type == "episode" else { return title ?? "" }
            var parts = [grandparentTitle ?? ""]
            if let season = parentIndex, let episode = index { parts.append("S\(season) E\(episode)") }
            if let title, !title.isEmpty { parts.append(title) }
            return parts.filter { !$0.isEmpty }.joined(separator: " · ")
        }
    }

    /// One version of an item. Section lists carry Media and Part; only the metadata request adds Streams.
    struct Media: Decodable, Equatable, Sendable {
        var id: String?
        var duration: Int?
        /// kb/s.
        var bitrate: Int?
        var width: Int?
        var height: Int?
        var container: String?
        var videoCodec: String?
        var videoProfile: String?
        var videoResolution: String?
        /// "24p", "PAL", "NTSC", "48p", "60p", …
        var videoFrameRate: String?
        var audioCodec: String?
        var audioProfile: String?
        var audioChannels: Int?
        var parts: [Part]

        init(id: String? = nil, duration: Int? = nil, bitrate: Int? = nil, width: Int? = nil, height: Int? = nil,
             container: String? = nil, videoCodec: String? = nil, videoProfile: String? = nil,
             videoResolution: String? = nil, videoFrameRate: String? = nil, audioCodec: String? = nil,
             audioProfile: String? = nil, audioChannels: Int? = nil, parts: [Part] = []) {
            self.id = id
            self.duration = duration
            self.bitrate = bitrate
            self.width = width
            self.height = height
            self.container = container
            self.videoCodec = videoCodec
            self.videoProfile = videoProfile
            self.videoResolution = videoResolution
            self.videoFrameRate = videoFrameRate
            self.audioCodec = audioCodec
            self.audioProfile = audioProfile
            self.audioChannels = audioChannels
            self.parts = parts
        }

        init(from decoder: Decoder) throws {
            let f = try PlexProbeFields(decoder)
            id = f.string("id")
            duration = f.int("duration")
            bitrate = f.int("bitrate")
            width = f.int("width")
            height = f.int("height")
            container = f.string("container")
            videoCodec = f.string("videoCodec")?.lowercased()
            videoProfile = f.string("videoProfile")?.lowercased()
            videoResolution = f.string("videoResolution")
            videoFrameRate = f.string("videoFrameRate")?.lowercased()
            audioCodec = f.string("audioCodec")?.lowercased()
            audioProfile = f.string("audioProfile")?.lowercased()
            audioChannels = f.int("audioChannels")
            parts = f.array("Part")
        }

        /// Every Part's streams, in order.
        var streams: [Stream] { parts.flatMap(\.streams) }
        /// True once a metadata response filled in the streams.
        var hasStreams: Bool { !streams.isEmpty }
    }

    struct Part: Decodable, Equatable, Sendable {
        var id: String?
        /// `/library/parts/{id}/{stamp}/file.ext`: the direct-play path (findings F).
        var key: String?
        var container: String?
        var size: Int64?
        var duration: Int?
        var streams: [Stream]

        init(id: String? = nil, key: String? = nil, container: String? = nil, size: Int64? = nil, duration: Int? = nil,
             streams: [Stream] = []) {
            self.id = id
            self.key = key
            self.container = container
            self.size = size
            self.duration = duration
            self.streams = streams
        }

        init(from decoder: Decoder) throws {
            let f = try PlexProbeFields(decoder)
            id = f.string("id")
            key = f.string("key")
            container = f.string("container")
            size = f.int64("size")
            duration = f.int("duration")
            streams = f.array("Stream")
        }
    }

    struct Stream: Decodable, Equatable, Sendable {
        enum Kind: Int, Sendable { case video = 1, audio = 2, subtitle = 3 }

        var id: String?
        /// 1 video, 2 audio, 3 subtitle.
        var streamType: Int?
        var index: Int?
        var codec: String?
        var profile: String?
        var bitrate: Int?
        var bitDepth: Int?
        var frameRate: Double?
        /// "progressive", "interlaced".
        var scanType: String?
        var colorPrimaries: String?
        var colorTrc: String?
        var colorSpace: String?
        var channels: Int?
        var audioChannelLayout: String?
        var language: String?
        var displayTitle: String?
        var extendedDisplayTitle: String?
        var isDefault: Bool?
        var forced: Bool?
        /// A sidecar subtitle's path (`/library/streams/{id}`); nil for embedded streams.
        var key: String?
        var doviPresent: Bool?
        var doviProfile: Int?
        var doviLevel: Int?
        var doviBLCompatID: Int?

        var kind: Kind? { streamType.flatMap(Kind.init) }

        init(id: String? = nil, streamType: Int? = nil, index: Int? = nil, codec: String? = nil, profile: String? = nil,
             bitrate: Int? = nil, bitDepth: Int? = nil, frameRate: Double? = nil, scanType: String? = nil,
             colorPrimaries: String? = nil, colorTrc: String? = nil, colorSpace: String? = nil, channels: Int? = nil,
             audioChannelLayout: String? = nil, language: String? = nil, displayTitle: String? = nil,
             extendedDisplayTitle: String? = nil, isDefault: Bool? = nil, forced: Bool? = nil, key: String? = nil,
             doviPresent: Bool? = nil, doviProfile: Int? = nil, doviLevel: Int? = nil, doviBLCompatID: Int? = nil) {
            self.id = id
            self.streamType = streamType
            self.index = index
            self.codec = codec
            self.profile = profile
            self.bitrate = bitrate
            self.bitDepth = bitDepth
            self.frameRate = frameRate
            self.scanType = scanType
            self.colorPrimaries = colorPrimaries
            self.colorTrc = colorTrc
            self.colorSpace = colorSpace
            self.channels = channels
            self.audioChannelLayout = audioChannelLayout
            self.language = language
            self.displayTitle = displayTitle
            self.extendedDisplayTitle = extendedDisplayTitle
            self.isDefault = isDefault
            self.forced = forced
            self.key = key
            self.doviPresent = doviPresent
            self.doviProfile = doviProfile
            self.doviLevel = doviLevel
            self.doviBLCompatID = doviBLCompatID
        }

        init(from decoder: Decoder) throws {
            let f = try PlexProbeFields(decoder)
            id = f.string("id")
            streamType = f.int("streamType")
            index = f.int("index")
            codec = f.string("codec")?.lowercased()
            profile = f.string("profile")?.lowercased()
            bitrate = f.int("bitrate")
            bitDepth = f.int("bitDepth")
            frameRate = f.double("frameRate")
            scanType = f.string("scanType")?.lowercased()
            colorPrimaries = f.string("colorPrimaries")?.lowercased()
            colorTrc = f.string("colorTrc")?.lowercased()
            colorSpace = f.string("colorSpace")?.lowercased()
            channels = f.int("channels")
            audioChannelLayout = f.string("audioChannelLayout")
            language = f.string("language")
            displayTitle = f.string("displayTitle")
            extendedDisplayTitle = f.string("extendedDisplayTitle")
            isDefault = f.bool("default")
            forced = f.bool("forced")
            key = f.string("key")
            doviPresent = f.bool("DOVIPresent")
            doviProfile = f.int("DOVIProfile")
            doviLevel = f.int("DOVILevel")
            doviBLCompatID = f.int("DOVIBLCompatID")
        }
    }

    /// A page of a section's items (`MediaContainer`).
    struct ItemPage: Equatable, Sendable {
        var items: [Item]
        /// The section's whole count, when the server says (`totalSize`).
        var totalSize: Int?
    }

    /// The answer to `/video/:/transcode/universal/decision` (findings F): the codes and texts, and the
    /// decision on each Part. Codes: 1000 direct play OK, 1001 direct play not available, 2000s/3000s transcode/errors.
    struct Decision: Equatable, Sendable {
        var generalDecisionCode: Int?
        var generalDecisionText: String?
        var directPlayDecisionCode: Int?
        var directPlayDecisionText: String?
        var transcodeDecisionCode: Int?
        var transcodeDecisionText: String?
        /// Each Part's `decision` ("directplay", "copy", "transcode"), in order.
        var partDecisions: [String]
        /// Step 2.4: each Part's Streams with a `decision` ("copy", "transcode", "burn"), in order.
        var streamDecisions: [StreamDecision] = []
    }

    /// Step 2.4: one stream of the decision's answer: its type, the codec it will have, and what the server does.
    struct StreamDecision: Equatable, Sendable {
        var streamType: Int?
        var codec: String?
        var decision: String?
    }
}

/// Reads any key of a JSON object leniently (see `PlexProbeModels`).
nonisolated struct PlexProbeFields {
    struct Key: CodingKey {
        var stringValue: String
        var intValue: Int? { nil }
        init(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }

    private let c: KeyedDecodingContainer<Key>

    init(_ decoder: Decoder) throws {
        c = try decoder.container(keyedBy: Key.self)
    }

    func string(_ name: String) -> String? {
        let key = Key(stringValue: name)
        if let value = try? c.decodeIfPresent(String.self, forKey: key) { return value }
        if let value = try? c.decodeIfPresent(Int64.self, forKey: key) { return String(value) }
        if let value = try? c.decodeIfPresent(Double.self, forKey: key) { return String(value) }
        return nil
    }

    func int64(_ name: String) -> Int64? {
        let key = Key(stringValue: name)
        if let value = try? c.decodeIfPresent(Int64.self, forKey: key) { return value }
        if let value = try? c.decodeIfPresent(Double.self, forKey: key), value.isFinite,
           abs(value) < 9e18 { return Int64(value) }
        if let text = try? c.decodeIfPresent(String.self, forKey: key) {
            let trimmed = text.trimmingCharacters(in: .whitespaces)
            if let value = Int64(trimmed) { return value }
            if let value = Double(trimmed), value.isFinite, abs(value) < 9e18 { return Int64(value) }
        }
        return nil
    }

    func int(_ name: String) -> Int? {
        int64(name).flatMap { Int(exactly: $0) }
    }

    func double(_ name: String) -> Double? {
        let key = Key(stringValue: name)
        if let value = try? c.decodeIfPresent(Double.self, forKey: key), value.isFinite { return value }
        if let text = try? c.decodeIfPresent(String.self, forKey: key),
           let value = Double(text.trimmingCharacters(in: .whitespaces)), value.isFinite { return value }
        return nil
    }

    /// true/false, 1/0, "1"/"0", "true"/"false".
    func bool(_ name: String) -> Bool? {
        let key = Key(stringValue: name)
        if let value = try? c.decodeIfPresent(Bool.self, forKey: key) { return value }
        if let value = try? c.decodeIfPresent(Int.self, forKey: key) { return value != 0 }
        if let text = try? c.decodeIfPresent(String.self, forKey: key) {
            switch text.lowercased() {
            case "1", "true": return true
            case "0", "false": return false
            default: return nil
            }
        }
        return nil
    }

    /// An array of objects; elements that don't decode are skipped, a missing or non-array value is `[]`.
    func array<T: Decodable>(_ name: String) -> [T] {
        let key = Key(stringValue: name)
        guard let elements = try? c.decodeIfPresent([PlexProbeSkippable<T>].self, forKey: key) else { return [] }
        return elements.compactMap(\.value)
    }

    func object<T: Decodable>(_ name: String) -> T? {
        try? c.decodeIfPresent(T.self, forKey: Key(stringValue: name))
    }
}

nonisolated struct PlexProbeSkippable<T: Decodable>: Decodable {
    var value: T?
    init(from decoder: Decoder) throws { value = try? T(from: decoder) }
}
#endif
