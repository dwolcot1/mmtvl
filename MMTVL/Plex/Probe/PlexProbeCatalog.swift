#if MMTVL_DEV || DEBUG
import Foundation
import os

/// M17 L18: the test matrix, found in the library rather than typed. Scans every movie and show library, files each
/// version of each item (a Media) into classes by its Media fields, then fetches the metadata (Streams) of at most
/// `candidatesPerClass` candidates per class, `concurrentRequests` at a time, and picks up to `picksPerClass` per class,
/// highest bitrate first. A class with no file is reported as none. Logs counts and rating keys only, never titles.
nonisolated enum PlexProbeCatalog {
    static let picksPerClass = 3
    static let candidatesPerClass = 60
    static let concurrentRequests = 8
    /// A safety stop for a runaway server: the most items read across every library in one scan.
    static let maxItemsScanned = 100_000

    /// L18's table. An item can be in several classes.
    enum MediaClass: String, CaseIterable, Sendable, Codable {
        case sdrFilm, hdr10, hlg, dv5, dv7, dv8BL1, dv8BL4
        case trueHD, trueHDAtmos, dtsHDMA, dtsX, lossySurround, sevenOne
        case pgs, ass, srt, sidecar
        case fps60, interlaced, mpeg2, vc1, av1, heavyRemux

        var title: String {
            switch self {
            case .sdrFilm: "SDR film"
            case .hdr10: "HDR10"
            case .hlg: "HLG"
            case .dv5: "Dolby Vision profile 5"
            case .dv7: "Dolby Vision profile 7"
            case .dv8BL1: "Dolby Vision profile 8.1"
            case .dv8BL4: "Dolby Vision profile 8.4"
            case .trueHD: "TrueHD"
            case .trueHDAtmos: "TrueHD Atmos"
            case .dtsHDMA: "DTS-HD MA"
            case .dtsX: "DTS:X"
            case .lossySurround: "Lossy surround"
            case .sevenOne: "7.1"
            case .pgs: "PGS subtitles"
            case .ass: "ASS subtitles"
            case .srt: "SRT subtitles"
            case .sidecar: "Sidecar subtitles"
            case .fps60: "60 fps"
            case .interlaced: "Interlaced"
            case .mpeg2: "MPEG-2"
            case .vc1: "VC-1"
            case .av1: "AV1"
            case .heavyRemux: "Heavy remux"
            }
        }
    }

    /// What a Media's list fields say about a class: in, out, or "needs the Streams".
    enum Verdict: Equatable, Sendable { case no, maybe, yes }

    /// One version of one item: what can be played and checked.
    struct Entry: Equatable, Sendable {
        var item: PlexProbeModels.Item
        var media: PlexProbeModels.Media
        /// Plex's `mediaIndex` (0-based, the version's place in the item's Media).
        var mediaIndex: Int
        var sectionTitle: String?

        var ratingKey: String { item.ratingKey ?? "" }
        var bitrate: Int { media.bitrate ?? 0 }
        /// The first Part's key: the direct-play path.
        var partKey: String? { media.parts.first?.key }
    }

    struct ClassResult: Equatable, Sendable {
        var mediaClass: MediaClass
        /// Highest bitrate first; empty = none in the library.
        var picks: [Entry]
        var isNone: Bool { picks.isEmpty }
        /// "none in the library" for an empty class (L18).
        var summary: String { isNone ? "none in the library" : "\(picks.count) found" }
    }

    struct Report: Equatable, Sendable {
        /// Every class, in `MediaClass.allCases` order.
        var classes: [ClassResult]
        var sectionsScanned: Int
        var itemsScanned: Int
        var metadataFetched: Int
        var metadataFailed: Int

        func result(_ mediaClass: MediaClass) -> ClassResult {
            classes.first { $0.mediaClass == mediaClass } ?? ClassResult(mediaClass: mediaClass, picks: [])
        }

        var noneClasses: [MediaClass] { classes.filter(\.isNone).map(\.mediaClass) }
    }

    enum ScanError: Error, Equatable {
        case unauthorized
        case http(Int)
    }

    struct Progress: Equatable, Sendable {
        enum Phase: Equatable, Sendable { case listing, reading }
        var phase: Phase
        var done: Int
        var total: Int
    }

    // MARK: Rules (L18)

    private static let hdrTransfers: Set<String> = ["smpte2084", "arib-std-b67"]
    private static let hdrCapableCodecs: Set<String> = ["hevc", "h265", "av1", "vp9"]
    private static let lossyCodecs: Set<String> = ["ac3", "eac3", "aac"]
    private static let dtsCodecs: Set<String> = ["dca", "dts"]

    /// From the list's Media fields alone. `.yes` classes need no Streams; `.maybe` ones are fetched.
    static func mediaVerdict(_ mediaClass: MediaClass, _ media: PlexProbeModels.Media) -> Verdict {
        let video = media.videoCodec ?? ""
        let audio = media.audioCodec ?? ""
        let fps = media.videoFrameRate ?? ""
        switch mediaClass {
        case .sdrFilm:
            return ["h264", "hevc", "h265"].contains(video) && fps == "24p" ? .maybe : .no
        case .hdr10, .hlg, .dv5, .dv7, .dv8BL1, .dv8BL4:
            return hdrCapableCodecs.contains(video) ? .maybe : .no
        case .trueHD:
            return audio == "truehd" ? .yes : .no
        case .trueHDAtmos:
            return audio == "truehd" ? .maybe : .no
        case .dtsHDMA:
            guard dtsCodecs.contains(audio) else { return .no }
            return media.audioProfile == "ma" ? .yes : .maybe
        case .dtsX:
            return dtsCodecs.contains(audio) ? .maybe : .no
        case .lossySurround:
            return lossyCodecs.contains(audio) && (media.audioChannels ?? 0) >= 6 ? .yes : .no
        case .sevenOne:
            return media.audioChannels == 8 ? .yes : .no
        case .pgs, .ass, .srt, .sidecar:
            // Subtitles aren't in the Media fields.
            return .maybe
        case .fps60:
            return ["60p", "50p"].contains(fps) ? .yes : .no
        case .interlaced:
            return ["ntsc", "pal", "60i", "50i"].contains(fps) || ["mpeg2video", "mpeg2", "vc1"].contains(video)
                ? .maybe : .no
        case .mpeg2:
            return ["mpeg2video", "mpeg2"].contains(video) ? .yes : .no
        case .vc1:
            return video == "vc1" ? .yes : .no
        case .av1:
            return video == "av1" ? .yes : .no
        case .heavyRemux:
            return (media.bitrate ?? 0) > 60_000 ? .yes : .no
        }
    }

    /// From a Media whose Streams are known (a metadata response).
    static func streamMatch(_ mediaClass: MediaClass, _ media: PlexProbeModels.Media) -> Bool {
        let streams = media.streams
        let video = streams.first { $0.kind == .video }
        let audios = streams.filter { $0.kind == .audio }
        let subtitles = streams.filter { $0.kind == .subtitle }
        func titles(_ stream: PlexProbeModels.Stream) -> String {
            [stream.displayTitle, stream.extendedDisplayTitle, stream.audioChannelLayout].compactMap { $0 }
                .joined(separator: " ").lowercased()
        }
        let isDV = video?.doviPresent == true || video?.doviProfile != nil
        switch mediaClass {
        case .sdrFilm:
            guard let video, ["h264", "hevc", "h265"].contains(video.codec ?? "") else { return false }
            let depth = video.bitDepth ?? (video.codec == "h264" ? 8 : nil)
            let is24 = media.videoFrameRate == "24p" || video.frameRate.map { (23.9...24.1).contains($0) } == true
            return depth == 8 && is24 && !hdrTransfers.contains(video.colorTrc ?? "") && !isDV
        case .hdr10:
            return video?.colorTrc == "smpte2084" && video?.doviPresent != true
        case .hlg:
            return video?.colorTrc == "arib-std-b67"
        case .dv5:
            return video?.doviProfile == 5
        case .dv7:
            return video?.doviProfile == 7
        case .dv8BL1:
            return video?.doviProfile == 8 && video?.doviBLCompatID == 1
        case .dv8BL4:
            return video?.doviProfile == 8 && video?.doviBLCompatID == 4
        case .trueHD:
            return audios.contains { $0.codec == "truehd" }
        case .trueHDAtmos:
            return audios.contains { $0.codec == "truehd" && titles($0).contains("atmos") }
        case .dtsHDMA:
            return audios.contains { dtsCodecs.contains($0.codec ?? "") && $0.profile == "ma" }
        case .dtsX:
            return audios.contains {
                dtsCodecs.contains($0.codec ?? "") && ($0.profile == "x" || titles($0).contains("dts:x")
                    || titles($0).contains("dts-x"))
            }
        case .lossySurround:
            return audios.contains { lossyCodecs.contains($0.codec ?? "") && ($0.channels ?? 0) >= 6 }
        case .sevenOne:
            return audios.contains { $0.channels == 8 }
        case .pgs:
            return subtitles.contains { $0.codec == "pgs" || $0.codec == "hdmv_pgs_subtitle" }
        case .ass:
            return subtitles.contains { $0.codec == "ass" || $0.codec == "ssa" }
        case .srt:
            return subtitles.contains { $0.codec == "srt" || $0.codec == "subrip" }
        case .sidecar:
            return subtitles.contains { !($0.key ?? "").isEmpty }
        case .fps60:
            if ["60p", "50p"].contains(media.videoFrameRate ?? "") { return true }
            guard let video, let rate = video.frameRate else { return false }
            return rate >= 49 && video.scanType != "interlaced"
        case .interlaced:
            return video?.scanType == "interlaced"
        case .mpeg2:
            return ["mpeg2video", "mpeg2"].contains(video?.codec ?? media.videoCodec ?? "")
        case .vc1:
            return (video?.codec ?? media.videoCodec) == "vc1"
        case .av1:
            return (video?.codec ?? media.videoCodec) == "av1"
        case .heavyRemux:
            return (media.bitrate ?? 0) > 60_000
        }
    }

    /// An entry's classes: by its Streams when they are known, else by the Media fields' `.yes` only.
    static func classes(of entry: Entry) -> [MediaClass] {
        MediaClass.allCases.filter { mediaClass in
            entry.media.hasStreams ? streamMatch(mediaClass, entry.media) : mediaVerdict(mediaClass, entry.media) == .yes
        }
    }

    /// Every playable version in the items. Items whose rating key isn't plain digits are skipped (it would go
    /// into a request path).
    static func entries(_ items: [PlexProbeModels.Item], sectionTitle: String? = nil) -> [Entry] {
        items.flatMap { item -> [Entry] in
            guard let key = item.ratingKey, PlexProbeAPI.isPlainKey(key) else { return [] }
            return item.media.enumerated().map { index, media in
                Entry(item: item, media: media, mediaIndex: index, sectionTitle: sectionTitle)
            }
        }
    }

    /// Highest bitrate first; ties by rating key, then version, so the order is stable.
    private static func byBitrate(_ a: Entry, _ b: Entry) -> Bool {
        if a.bitrate != b.bitrate { return a.bitrate > b.bitrate }
        if a.ratingKey != b.ratingKey { return a.ratingKey < b.ratingKey }
        return a.mediaIndex < b.mediaIndex
    }

    /// The rating keys whose metadata is worth fetching: per class, the `.maybe` entries, highest bitrate first, at
    /// most `limit` per class. In first-needed order, no repeats.
    static func candidateKeys(_ entries: [Entry], limit: Int = candidatesPerClass) -> [String] {
        let sorted = entries.sorted(by: byBitrate)
        var keys: [String] = []
        var seen = Set<String>()
        for mediaClass in MediaClass.allCases {
            let candidates = sorted.filter { mediaVerdict(mediaClass, $0.media) == .maybe }.prefix(limit)
            for entry in candidates where seen.insert(entry.ratingKey).inserted {
                keys.append(entry.ratingKey)
            }
        }
        return keys
    }

    /// Puts fetched Streams into the entries: each version by its Media `id`, else by its place.
    static func merge(_ entries: [Entry], details: [String: PlexProbeModels.Item]) -> [Entry] {
        entries.map { entry in
            guard let detail = details[entry.ratingKey] else { return entry }
            var updated = entry
            if let id = entry.media.id, let match = detail.media.first(where: { $0.id == id }) {
                updated.media = match
            } else if entry.mediaIndex < detail.media.count {
                updated.media = detail.media[entry.mediaIndex]
            }
            return updated
        }
    }

    /// L18: up to `perClass` entries per class, highest bitrate first; every class listed, empty ones as none.
    static func pick(_ entries: [Entry], perClass: Int = picksPerClass) -> [ClassResult] {
        let sorted = entries.sorted(by: byBitrate)
        let classified = sorted.map { ($0, Set(classes(of: $0))) }
        return MediaClass.allCases.map { mediaClass in
            ClassResult(mediaClass: mediaClass,
                        picks: Array(classified.filter { $0.1.contains(mediaClass) }.map(\.0).prefix(perClass)))
        }
    }

    // MARK: Scan

    /// Lists every movie and show library, classifies, fetches candidates' metadata and picks (L18). Throws when the
    /// libraries or a page of items can't be read, and `CancellationError` when cancelled; a failed metadata fetch
    /// leaves that item on its Media. A library stops at a page that brings no new rating key (a server ignoring
    /// `X-Plex-Container-Start`), and the scan reads at most `maxItems` items in all.
    static func scan(network: PlexNetwork, server: URL, token: String, client: PlexAPI.ClientInfo,
                     maxItems: Int = maxItemsScanned,
                     progress: (@Sendable (Progress) -> Void)? = nil) async throws -> Report {
        let logger = Logger(subsystem: "dev.mmtvl.launcher", category: "PlexProbe")
        let sections = try PlexProbeAPI.decodeSections(
            try await fetch(network, PlexProbeAPI.sectionsRequest(server: server, token: token, client)))
        let scanned = sections.compactMap { section -> (PlexProbeModels.Section, PlexProbeAPI.ItemType)? in
            guard let key = section.key, PlexProbeAPI.isPlainKey(key), let type = PlexProbeAPI.ItemType(sectionType: section.type)
            else { return nil }
            return (section, type)
        }
        var all: [Entry] = []
        var itemCount = 0
        listing: for (index, (section, type)) in scanned.enumerated() {
            progress?(Progress(phase: .listing, done: index, total: scanned.count))
            var start = 0
            var seenKeys = Set<String>()
            var previousFirstKey: String?
            while itemCount < maxItems {
                try Task.checkCancellation()
                guard let request = PlexProbeAPI.sectionItemsRequest(
                    server: server, token: token, client, sectionKey: section.key ?? "", type: type, start: start)
                else { continue listing }
                let page = try PlexProbeAPI.decodeItemPage(try await fetch(network, request))
                let firstKey = page.items.first?.ratingKey
                let fresh = page.items.filter { item in item.ratingKey.map { seenKeys.insert($0).inserted } ?? true }
                if page.items.isEmpty || (firstKey != nil && firstKey == previousFirstKey)
                    || !fresh.contains(where: { $0.ratingKey != nil }) {
                    if !page.items.isEmpty {
                        logger.error("Probe scan: a library repeated a page; stopped it at \(start) items")
                    }
                    break
                }
                previousFirstKey = firstKey
                let kept = Array(fresh.prefix(maxItems - itemCount))
                itemCount += kept.count
                all += entries(kept, sectionTitle: section.title)
                start += page.items.count
                if page.items.count < PlexProbeAPI.pageSize { break }
                if let total = page.totalSize, start >= total { break }
            }
            if itemCount >= maxItems {
                logger.error("Probe scan: stopped at \(maxItems) items")
                break
            }
        }
        logger.info("Probe scan: \(scanned.count) libraries, \(itemCount) items, \(all.count) versions")

        let keys = candidateKeys(all)
        progress?(Progress(phase: .reading, done: 0, total: keys.count))
        var details: [String: PlexProbeModels.Item] = [:]
        var failed = 0
        await withTaskGroup(of: (String, PlexProbeModels.Item?).self) { group in
            var pending = keys.makeIterator()
            func addNext() -> Bool {
                // Cancelled: queue nothing more, and stop what runs.
                guard !Task.isCancelled else {
                    group.cancelAll()
                    return false
                }
                while let key = pending.next() {
                    guard let request = PlexProbeAPI.metadataRequest(server: server, token: token, client,
                                                                     ratingKey: key) else { continue }
                    group.addTask {
                        let item = (try? await fetch(network, request)).flatMap { try? PlexProbeAPI.decodeMetadata($0) }
                        return (key, item ?? nil)
                    }
                    return true
                }
                return false
            }
            for _ in 0..<concurrentRequests where !addNext() { break }
            var done = 0
            while let (key, item) = await group.next() {
                done += 1
                if let item { details[key] = item } else { failed += 1 }
                progress?(Progress(phase: .reading, done: done, total: keys.count))
                _ = addNext()
            }
        }
        try Task.checkCancellation()
        if failed > 0 { logger.error("Probe scan: \(failed) of \(keys.count) metadata requests failed") }
        let classes = pick(merge(all, details: details))
        logger.info("""
            Probe scan: \(details.count) items read; classes with none: \
            \(classes.filter(\.isNone).map(\.mediaClass.rawValue).joined(separator: ","), privacy: .public)
            """)
        return Report(classes: classes, sectionsScanned: scanned.count, itemsScanned: itemCount,
                      metadataFetched: details.count, metadataFailed: failed)
    }

    private static func fetch(_ network: PlexNetwork, _ request: URLRequest) async throws -> Data {
        let (data, code) = try await network.send(request)
        if code == 401 { throw ScanError.unauthorized }
        guard (200..<300).contains(code) else { throw ScanError.http(code) }
        return data
    }
}
#endif
