#if MMTVL_DEV || DEBUG
import Darwin
import Foundation

/// M17 L19: every playback leaves one line in `results.jsonl`, in this build's own settings folder
/// (`~/Library/Application Support/<AppVariant.supportFolderName>/probe/results.jsonl`: "MMTVL Dev" in MMTVL Dev, "MMTVL"
/// in a Debug build). A file is identified by its rating key, its version (`mediaIndex`) and its title; the file stays
/// on the Mac. Never in a record: the token, the server's host, a part key, a file path or a URL. The findings report
/// takes classes, codecs and numbers from it, never titles. Titles are never logged (L15).
nonisolated enum PlexProbeResults {
    static let fileName = "results.jsonl"

    /// `<support folder>/probe/results.jsonl`.
    static var defaultURL: URL {
        URL.applicationSupportDirectory
            .appending(path: AppVariant.supportFolderName, directoryHint: .isDirectory)
            .appending(path: "probe", directoryHint: .isDirectory)
            .appending(path: fileName)
    }

    /// L19's verdict tags, entered with the remote.
    enum Tag: String, Codable, CaseIterable, Sendable {
        case wrongColours, tooDark, tooBright, banding, stutter, noSound, wrongSpeakers, lipSync, subtitles

        var title: String {
            switch self {
            case .wrongColours: "Wrong Colours"
            case .tooDark: "Too Dark"
            case .tooBright: "Too Bright"
            case .banding: "Banding"
            case .stutter: "Stutter"
            case .noSound: "No Sound"
            case .wrongSpeakers: "Wrong Speakers"
            case .lipSync: "Lip Sync"
            case .subtitles: "Subtitles"
            }
        }
    }

    /// Good, or Problem with tags (in `Tag.allCases` order), or (step 4.1a, L19's "explicit skip") skipped: the sheet
    /// showed and was left without an answer (Back, Home, power-off), unlike a record with no verdict, never asked.
    struct Verdict: Codable, Equatable, Sendable {
        enum Rating: String, Codable, Sendable { case good, problem, skipped }
        var rating: Rating
        var tags: [Tag]

        static let good = Verdict(rating: .good, tags: [])
        static let skipped = Verdict(rating: .skipped, tags: [])
        static func problem(_ tags: Set<Tag>) -> Verdict {
            Verdict(rating: .problem, tags: Tag.allCases.filter(tags.contains))
        }
    }

    /// A Stream's facts (L18's fields): no titles, languages' display names or sidecar paths.
    struct StreamFacts: Codable, Equatable, Sendable {
        var type: Int?
        var codec: String?
        var profile: String?
        var bitDepth: Int?
        var frameRate: Double?
        var scanType: String?
        var colorPrimaries: String?
        var colorTrc: String?
        var colorSpace: String?
        var channels: Int?
        var audioChannelLayout: String?
        var doviProfile: Int?
        var doviBLCompatID: Int?
        var sidecar: Bool

        init(_ stream: PlexProbeModels.Stream) {
            type = stream.streamType
            codec = stream.codec
            profile = stream.profile
            bitDepth = stream.bitDepth
            frameRate = stream.frameRate
            scanType = stream.scanType
            colorPrimaries = stream.colorPrimaries
            colorTrc = stream.colorTrc
            colorSpace = stream.colorSpace
            channels = stream.channels
            audioChannelLayout = stream.audioChannelLayout
            doviProfile = stream.doviProfile
            doviBLCompatID = stream.doviBLCompatID
            sidecar = stream.key != nil
        }
    }

    /// The file's Media facts and its streams.
    struct FileFacts: Codable, Equatable, Sendable {
        var container: String?
        /// kb/s.
        var bitrate: Int?
        var width: Int?
        var height: Int?
        var videoCodec: String?
        var videoProfile: String?
        var videoResolution: String?
        var videoFrameRate: String?
        var audioCodec: String?
        var audioChannels: Int?
        var durationMilliseconds: Int?
        var streams: [StreamFacts]

        init(_ media: PlexProbeModels.Media) {
            container = media.container
            bitrate = media.bitrate
            width = media.width
            height = media.height
            videoCodec = media.videoCodec
            videoProfile = media.videoProfile
            videoResolution = media.videoResolution
            videoFrameRate = media.videoFrameRate
            audioCodec = media.audioCodec
            audioChannels = media.audioChannels
            durationMilliseconds = media.duration
            streams = media.streams.map(StreamFacts.init)
        }
    }

    /// The server's decision (codes and texts).
    struct DecisionFacts: Codable, Equatable, Sendable {
        var generalCode: Int?
        var generalText: String?
        var directPlayCode: Int?
        var directPlayText: String?
        var transcodeCode: Int?
        var transcodeText: String?
        var parts: [String]

        init(_ decision: PlexProbeModels.Decision) {
            generalCode = decision.generalDecisionCode
            generalText = decision.generalDecisionText
            directPlayCode = decision.directPlayDecisionCode
            directPlayText = decision.directPlayDecisionText
            transcodeCode = decision.transcodeDecisionCode
            transcodeText = decision.transcodeDecisionText
            parts = decision.partDecisions
        }
    }

    /// An option changed during playback (L20), seconds after the load.
    struct OptionChange: Codable, Equatable, Sendable {
        var name: String
        var value: String
        var seconds: Double
    }

    /// One seek of the seek test: the target (a fraction of the file) and the time from the command to mpv's
    /// `playback-restart`; nil = no restart within the timeout.
    struct SeekSample: Codable, Equatable, Sendable {
        var fraction: Double
        var milliseconds: Int?
    }

    /// The draws of the probe's video layer over the whole playback (`PlaybackStats.RenderTimings`, summed).
    struct RenderTotals: Codable, Equatable, Sendable {
        var draws = 0
        var updates = 0
        var slowDraws = 0
        var longestRenderMilliseconds = 0.0
        var longestUpdateToDrawMilliseconds = 0.0
        var longestDrawGapMilliseconds = 0.0

        /// Step 4.1c: `countingGap` false inside a seek window (`PlexProbeRenderLedger`): the gap isn't a stutter.
        mutating func add(_ timings: PlaybackStats.RenderTimings, countingGap: Bool = true) {
            draws += timings.draws
            updates += timings.updates
            slowDraws += timings.slowDraws
            longestRenderMilliseconds = max(longestRenderMilliseconds, Double(timings.longestNanos) / 1_000_000)
            longestUpdateToDrawMilliseconds = max(longestUpdateToDrawMilliseconds,
                                                  Double(timings.longestUpdateToDrawNanos) / 1_000_000)
            if countingGap {
                longestDrawGapMilliseconds = max(longestDrawGapMilliseconds,
                                                 Double(timings.longestDrawGapNanos) / 1_000_000)
            }
        }
    }

    /// One playback (L19).
    struct Record: Codable, Equatable, Sendable {
        /// The record's layout version (2: step 4.1a's `decisionStatus`, `decisionVariant`, `renderer` and the skipped
        /// verdict; 3: step 4.1c's `measures`, `playlist`, `server` and `diagnosis`; 4: step 4.4's `audioOutput`).
        var version = 4
        /// When the playback started.
        var date: Date
        var ratingKey: String
        /// Plex's `mediaIndex`: which version of the item.
        var mediaIndex: Int
        /// On screen and in this file only, never logged.
        var title: String
        /// `PlexProbeCatalog.MediaClass` raw values.
        var classes: [String]
        var file: FileFacts
        /// `direct` (the part), or step 2.4's transcode check's request name.
        var mode: String
        var startPercent: Int?
        var decision: DecisionFacts?
        /// Step 4.1a: the decision's HTTP status when it wasn't 2xx (0: no answer); nil when it was, or none was asked.
        var decisionStatus: Int?
        /// Step 4.1a: the `PlexProbeDecisionVariant` the decision was asked with ("baseline", …).
        var decisionVariant: String?
        /// Step 4.1a: the renderer that drew (`gpu` or `gpu-next`), as mpv reported when it made the render context;
        /// nil when mpv didn't say (the asked-for one is `options["renderer"]`).
        var renderer: String?
        /// The options in force when the playback ended (L20), by name.
        var options: [String: String]
        var optionChanges: [OptionChange] = []
        /// What mpv reported last (`PlexProbeSnapshot.propertyNames`), by property name.
        var mpv: [String: String] = [:]
        var render = RenderTotals()
        var firstFrameMilliseconds: Int?
        /// Left/Right, Rewind/Fast Forward: command to `playback-restart`.
        var seekMilliseconds: [Int] = []
        /// The seek test, when it ran (to the end or until Back).
        var seekTest: [SeekSample]?
        /// `eof`, `back`, `failed`, `home`, `stopped`.
        var ended: String?
        /// mpv's redacted error line, for a failed load.
        var error: String?
        /// nil: never asked (the playback failed, never showed a frame, or was replaced); `skipped`: the sheet showed
        /// and was left without an answer.
        var verdict: Verdict?
        /// Step 4.1c: stalls, seek waits and the cache lead (`render.longestDrawGapMilliseconds` leaves seeks out
        /// from version 3); nil when the playback never showed a frame.
        var measures: PlexProbeMeasures.Playback?
        /// Step 4.1c, transcodes: the media playlist's shape when it was first fetched.
        var playlist: PlexProbeMeasures.PlaylistShape?
        /// Step 4.1c, transcodes: the server's own view of the session (`GET /transcode/sessions`, every 5 s).
        var server: PlexProbeMeasures.ServerView?
        /// Step 4.1c: `PlexProbeMeasures.belowRealTime` when it applies; a fixed sentence.
        var diagnosis: String?
        /// Step 4.4: where the sound went (mpv's device, macOS's default output, channels and layout), last reading.
        var audioOutput: PlexProbeAudioOutput?
    }

    // MARK: Encoding

    static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        // One line per record: never pretty-printed.
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    /// The record as one JSON line, newline included.
    static func line(_ record: Record) throws -> Data {
        var data = try encoder().encode(record)
        data.append(0x0A)
        return data
    }

    /// Every line that decodes, in order; others (a torn write, a hand edit) are skipped.
    static func records(in data: Data) -> [Record] {
        let decoder = decoder()
        return data.split(separator: 0x0A).compactMap { try? decoder.decode(Record.self, from: Data($0)) }
    }

    // MARK: The file

    enum StoreError: Error, Equatable { case open(Int32), write(Int32) }

    /// Appends records to one file. The folder is made 0700 and the file 0600 when missing; the file is opened with
    /// `O_APPEND` (never truncated or rewritten) and `O_NOFOLLOW` (a link in its place is refused), one `write` per line.
    struct Store: Sendable {
        let url: URL

        static let live = Store(url: PlexProbeResults.defaultURL)

        func append(_ record: Record) throws {
            let data = try PlexProbeResults.line(record)
            let folder = url.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true,
                                                    attributes: [.posixPermissions: 0o700])
            let fd = open(url.path, O_WRONLY | O_APPEND | O_CREAT | O_NOFOLLOW | O_CLOEXEC, 0o600)
            guard fd >= 0 else { throw StoreError.open(errno) }
            defer { close(fd) }
            let written = data.withUnsafeBytes { buffer in write(fd, buffer.baseAddress, buffer.count) }
            guard written == data.count else { throw StoreError.write(written < 0 ? errno : EIO) }
        }

        func read() -> [Record] {
            (try? Data(contentsOf: url)).map(PlexProbeResults.records(in:)) ?? []
        }
    }
}
#endif
