#if MMTVL_DEV || DEBUG
import CoreFoundation
import Foundation

/// M17 step 4.1c: measurements only, to tell whether a transcode buffers because the server converts below real time
/// or because of the client. Numbers, booleans and fixed words; never a URI, host, title, file name, session id or
/// any free text from a server answer.
nonisolated enum PlexProbeMeasures {
    /// mpv's `paused-for-cache` after the first frame and outside seeks: how often playback waited for data.
    struct Stalls: Codable, Equatable, Sendable {
        var count = 0
        var totalMilliseconds = 0
        var longestMilliseconds = 0
    }

    /// From a seek command to mpv's `playback-restart` (user seeks and the seek test alike). `unfinished`: seeks that
    /// never restarted (the playback ended or reloaded first).
    struct SeekWaits: Codable, Equatable, Sendable {
        var count = 0
        var longestMilliseconds = 0
        var unfinished = 0
    }

    /// `demuxer-cache-duration`, sampled every `PlexProbePlaybackMeter.cacheInterval` after the first frame and
    /// outside seeks: how many seconds of media mpv had ahead.
    struct CacheLead: Codable, Equatable, Sendable {
        var samples = 0
        var minSeconds: Double?
        var lastSeconds: Double?
    }

    /// What the player measured over one playback.
    struct Playback: Codable, Equatable, Sendable {
        var stalls = Stalls()
        var seekWaits = SeekWaits()
        var cache = CacheLead()
        /// The last `time-pos` mpv reported (seconds).
        var lastPosition: Double?
    }

    // MARK: The media playlist's shape (once, at the start)

    struct PlaylistShape: Codable, Equatable, Sendable {
        var endList: Bool
        /// `vod`, `event`, `none` (no tag) or `other`.
        var playlistType: String
        /// `#EXT-X-TARGETDURATION`, seconds; nil when missing or unreadable.
        var targetDuration: Int?
        /// `#EXTINF` lines.
        var segments: Int

        /// Reads tags only; never keeps a URI.
        static func parse(_ text: String) -> PlaylistShape {
            var shape = PlaylistShape(endList: false, playlistType: "none", targetDuration: nil, segments: 0)
            for raw in text.split(whereSeparator: \.isNewline) {
                let line = raw.trimmingCharacters(in: .whitespaces)
                guard line.hasPrefix("#") else { continue }
                if line.hasPrefix("#EXTINF") {
                    shape.segments += 1
                } else if line == "#EXT-X-ENDLIST" {
                    shape.endList = true
                } else if line.hasPrefix("#EXT-X-PLAYLIST-TYPE:") {
                    let value = line.dropFirst("#EXT-X-PLAYLIST-TYPE:".count).trimmingCharacters(in: .whitespaces).uppercased()
                    shape.playlistType = switch value { case "VOD": "vod"; case "EVENT": "event"; default: "other" }
                } else if line.hasPrefix("#EXT-X-TARGETDURATION:") {
                    let value = line.dropFirst("#EXT-X-TARGETDURATION:".count).trimmingCharacters(in: .whitespaces)
                    shape.targetDuration = value.count <= 6 ? Int(value) : nil
                }
            }
            return shape
        }

        /// "type event · target 6 s · 3 segments · no end list".
        var summary: String {
            "type \(playlistType) · target \(targetDuration.map { "\($0) s" } ?? "?") · \(segments) segments · "
                + (endList ? "end list" : "no end list")
        }
    }

    // MARK: The server's own view of the session

    /// One poll's fields from the server's transcode session (`GET /transcode/sessions`). Field names from
    /// python-plexapi's `TranscodeSession._loadData` (plexapi/media.py) and Tautulli's `pmsconnect.py`
    /// (`get_session_each`), both reading the server's XML; **unverified**: that the JSON form uses the same names
    /// and types, the units of `maxOffsetAvailable` (taken as seconds of media, like Tautulli's rounding suggests), and
    /// that the session's `key` ends with the `session` the probe sent. A server that differs shows up as `absent`
    /// polls (no match) or nil fields in the record.
    struct SessionPoll: Equatable, Sendable {
        var speed: Double?
        var throttled: Bool?
        var progress: Double?
        var maxOffsetAvailable: Double?
        var complete: Bool?
        /// `transcodeHwDecoding` / `transcodeHwEncoding` (an engine name, or missing/empty for software), as a word of
        /// `hardwareEngines`, else "other"; nil when missing or empty.
        var hwDecoding: String?
        var hwEncoding: String?
        var hwFullPipeline: Bool?
        var hwRequested: Bool?
        /// `videoDecision` / `audioDecision` as a word of `decisions`, else "other".
        var videoDecision: String?
        var audioDecision: String?
    }

    /// The fixed vocabularies (anything else is "other"). Decisions: Tautulli's values; engines: FFmpeg's hwaccel
    /// names the server is known to report (unverified beyond `videotoolbox` on a Mac).
    static let decisions: Set<String> = ["transcode", "copy", "directplay", "burn"]
    static let hardwareEngines: Set<String> = ["videotoolbox", "vaapi", "qsv", "nvdec", "nvenc", "cuda", "mediacodec",
                                               "dxva2", "d3d11va", "mf", "v4l2m2m", "amf"]

    /// Every poll of one transcode playback, summed.
    struct ServerView: Codable, Equatable, Sendable {
        /// Polls that found the session.
        var polls = 0
        /// No answer, a non-2xx status, or an unreadable or oversized body.
        var failedPolls = 0
        /// Answered, but the probe's session wasn't listed.
        var absentPolls = 0
        var speedSamples = 0
        var speedMin: Double?
        var speedLast: Double?
        var speedMean: Double?
        var throttledLast: Bool?
        var throttledPolls = 0
        var progressLast: Double?
        var maxOffsetLast: Double?
        var completeLast: Bool?
        var hwDecoding: String?
        var hwEncoding: String?
        var hwFullPipeline: Bool?
        var hwRequested: Bool?
        var videoDecision: String?
        var audioDecision: String?
        /// `maxOffsetAvailable − time-pos`: how far ahead of playback the server has converted (seconds).
        var aheadMinSeconds: Double?
        var aheadLastSeconds: Double?

        /// `position`: mpv's `time-pos` when the poll answered.
        mutating func add(_ poll: SessionPoll, position: Double?) {
            polls += 1
            if let speed = poll.speed {
                speedSamples += 1
                speedMin = min(speedMin ?? speed, speed)
                speedLast = speed
                speedMean = ((speedMean ?? 0) * Double(speedSamples - 1) + speed) / Double(speedSamples)
            }
            if let throttled = poll.throttled {
                throttledLast = throttled
                if throttled { throttledPolls += 1 }
            }
            if let progress = poll.progress { progressLast = progress }
            if let complete = poll.complete { completeLast = complete }
            if let offset = poll.maxOffsetAvailable {
                maxOffsetLast = offset
                if let position {
                    let ahead = offset - position
                    aheadMinSeconds = min(aheadMinSeconds ?? ahead, ahead)
                    aheadLastSeconds = ahead
                }
            }
            hwDecoding = poll.hwDecoding ?? hwDecoding
            hwEncoding = poll.hwEncoding ?? hwEncoding
            hwFullPipeline = poll.hwFullPipeline ?? hwFullPipeline
            hwRequested = poll.hwRequested ?? hwRequested
            videoDecision = poll.videoDecision ?? videoDecision
            audioDecision = poll.audioDecision ?? audioDecision
        }

        /// "speed 0.7 (min 0.6) · throttled no · ahead 3 s · hw decode no / encode no" (the engine's name is in the
        /// record and the log).
        var summary: String {
            guard polls > 0 else { return "no session read" }
            func number(_ value: Double?) -> String { value.map { String(format: "%.1f", $0) } ?? "?" }
            return ["speed \(number(speedLast)) (min \(number(speedMin)))",
                    "throttled \(throttledLast.map { $0 ? "yes" : "no" } ?? "?")",
                    "ahead \(aheadLastSeconds.map { String(format: "%.0f s", $0) } ?? "?")",
                    "hw decode \(hwDecoding == nil ? "no" : "yes") / encode \(hwEncoding == nil ? "no" : "yes")"]
                .joined(separator: " · ")
        }

        /// "polls 12 · failed 0 · not listed 0 · mean 0.7 · video transcode · audio copy".
        var counts: String {
            var parts = ["polls \(polls)", "failed \(failedPolls)", "not listed \(absentPolls)"]
            if let speedMean { parts.append(String(format: "mean %.2f", speedMean)) }
            if let videoDecision { parts.append("video \(videoDecision)") }
            if let audioDecision { parts.append("audio \(audioDecision)") }
            return parts.joined(separator: " · ")
        }
    }

    // MARK: Showing them

    /// The fixed sentence for a transcode that stalled while the server's mean speed was under 1.0.
    static let belowRealTime = "Server below real time: the transcode stalled while the server converted slower than playback."

    /// `belowRealTime` when a transcode stalled and the server's mean speed is under 1.0; else nil.
    static func diagnosis(isTranscode: Bool, playback: Playback?, server: ServerView?) -> String? {
        guard isTranscode, let playback, playback.stalls.count > 0, let mean = server?.speedMean, mean < 1.0 else {
            return nil
        }
        return belowRealTime
    }

    static func seconds(_ milliseconds: Int) -> String { String(format: "%.1f s", Double(milliseconds) / 1000) }

    /// The stats panel's lines.
    static func lines(_ playback: Playback, server: ServerView?, playlist: PlaylistShape?) -> [String] {
        let stalls = playback.stalls
        let seeks = playback.seekWaits
        var lines = [
            stalls.count == 0 ? "Stalls 0"
                : "Stalls \(stalls.count) · \(seconds(stalls.totalMilliseconds)) · longest \(seconds(stalls.longestMilliseconds))",
            (seeks.count == 0 ? "Seeks 0" : "Seeks \(seeks.count) · longest \(seconds(seeks.longestMilliseconds))")
                + (seeks.unfinished > 0 ? " · \(seeks.unfinished) unfinished" : ""),
            playback.cache.lastSeconds.map {
                String(format: "Cache %.1f s (min %.1f)", $0, playback.cache.minSeconds ?? $0)
            } ?? "Cache –",
        ]
        if let server {
            lines.append("Server: " + server.summary)
            lines.append("Server " + server.counts)
        }
        if let playlist { lines.append("Playlist: " + playlist.summary) }
        return lines
    }

    /// The end-of-playback log line for a transcode: numbers and fixed words only.
    static func logLine(mode: String, playback: Playback?, server: ServerView?, playlist: PlaylistShape?) -> String {
        let p = playback ?? Playback()
        var parts = [
            "stalls \(p.stalls.count) total \(p.stalls.totalMilliseconds) ms longest \(p.stalls.longestMilliseconds) ms",
            "seeks \(p.seekWaits.count) longest \(p.seekWaits.longestMilliseconds) ms unfinished \(p.seekWaits.unfinished)",
            "cache min \(p.cache.minSeconds.map { String(format: "%.1f", $0) } ?? "?") last \(p.cache.lastSeconds.map { String(format: "%.1f", $0) } ?? "?") s",
        ]
        if let server {
            func number(_ value: Double?) -> String { value.map { String(format: "%.2f", $0) } ?? "?" }
            parts.append("server polls \(server.polls) failed \(server.failedPolls) absent \(server.absentPolls) "
                         + "speed min \(number(server.speedMin)) last \(number(server.speedLast)) mean \(number(server.speedMean)) "
                         + "throttled \(server.throttledPolls)/\(server.polls) ahead min \(number(server.aheadMinSeconds)) "
                         + "last \(number(server.aheadLastSeconds)) s progress \(number(server.progressLast)) "
                         + "complete \(server.completeLast.map { $0 ? "yes" : "no" } ?? "?") "
                         + "hw \(server.hwDecoding ?? "no")/\(server.hwEncoding ?? "no") "
                         + "video \(server.videoDecision ?? "?") audio \(server.audioDecision ?? "?")")
        }
        if let playlist { parts.append("playlist " + playlist.summary) }
        return "Probe: \(mode) measures: " + parts.joined(separator: " · ")
    }
}

/// M17 step 4.1c: reads the server's transcode sessions. One read-only GET (L17), the token in the header only (L15),
/// the row's identity headers; the answer is parsed for the probe's own session's named fields and dropped. The answer
/// lists every session on the server, with user names, titles and file paths: none of it is kept, shown or logged.
nonisolated enum PlexProbeServerSessions {
    /// Bodies larger than this aren't parsed (a failed poll).
    static let maxBodyBytes = 256 * 1024

    /// `GET /transcode/sessions` (python-plexapi's `PlexServer.transcodeSessions()`); nil for a server that isn't https.
    static func request(server: URL, token: String, _ client: PlexAPI.ClientInfo,
                        variant: PlexProbeDecisionVariant) -> URLRequest? {
        guard server.scheme?.lowercased() == "https" else { return nil }
        var request = URLRequest(url: server.appending(path: "transcode/sessions"))
        request.httpMethod = "GET"
        request.timeoutInterval = 4
        for (name, value) in PlexAPI.headers(client, token: token) { request.setValue(value, forHTTPHeaderField: name) }
        variant.applyHeaders(to: &request)
        return request
    }

    enum Outcome: Equatable, Sendable {
        case found(PlexProbeMeasures.SessionPoll)
        /// The answer lists no session with the probe's id.
        case absent
        /// Oversized, or not the expected JSON.
        case unreadable
    }

    /// The probe's session (`key` "/transcode/sessions/<session>") in a JSON answer.
    static func parse(_ data: Data, session: String) -> Outcome {
        guard data.count <= maxBodyBytes,
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let container = root["MediaContainer"] as? [String: Any] else { return .unreadable }
        guard let sessions = container["TranscodeSession"] as? [[String: Any]] else {
            // An empty container may leave the array out.
            return container["TranscodeSession"] == nil ? .absent : .unreadable
        }
        guard let entry = sessions.first(where: { isOurs($0["key"], session: session) }) else { return .absent }
        return .found(PlexProbeMeasures.SessionPoll(
            speed: number(entry["speed"]),
            throttled: bool(entry["throttled"]),
            progress: number(entry["progress"]),
            maxOffsetAvailable: number(entry["maxOffsetAvailable"]),
            complete: bool(entry["complete"]),
            hwDecoding: word(entry["transcodeHwDecoding"], in: PlexProbeMeasures.hardwareEngines),
            hwEncoding: word(entry["transcodeHwEncoding"], in: PlexProbeMeasures.hardwareEngines),
            hwFullPipeline: bool(entry["transcodeHwFullPipeline"]),
            hwRequested: bool(entry["transcodeHwRequested"]),
            videoDecision: word(entry["videoDecision"], in: PlexProbeMeasures.decisions),
            audioDecision: word(entry["audioDecision"], in: PlexProbeMeasures.decisions)))
    }

    static func isOurs(_ key: Any?, session: String) -> Bool {
        guard let key = key as? String, !session.isEmpty else { return false }
        return key == "/transcode/sessions/\(session)" || key.split(separator: "/").last.map(String.init) == session
    }

    private static func isBoolean(_ value: Any) -> Bool {
        guard let number = value as? NSNumber else { return false }
        return CFGetTypeID(number) == CFBooleanGetTypeID()
    }

    /// A finite number, or a short numeric string; a JSON boolean isn't one.
    static func number(_ value: Any?) -> Double? {
        guard let value, !isBoolean(value) else { return nil }
        let result: Double?
        if let number = value as? NSNumber {
            result = number.doubleValue
        } else if let text = value as? String, text.count <= 24 {
            result = Double(text)
        } else {
            result = nil
        }
        return result.flatMap { $0.isFinite ? $0 : nil }
    }

    /// A JSON boolean, 0/1, or "0"/"1".
    static func bool(_ value: Any?) -> Bool? {
        guard let value else { return nil }
        if isBoolean(value) { return (value as? NSNumber)?.boolValue }
        if let number = value as? NSNumber {
            return number.doubleValue == 1 ? true : number.doubleValue == 0 ? false : nil
        }
        if let text = value as? String { return text == "1" || text == "true" ? true : text == "0" || text == "false" ? false : nil }
        return nil
    }

    /// A word of `vocabulary` (any case), "other" for any other non-empty string, nil when missing or empty.
    static func word(_ value: Any?, in vocabulary: Set<String>) -> String? {
        guard let text = value as? String, !text.isEmpty else { return nil }
        let lowered = text.lowercased()
        return vocabulary.contains(lowered) ? lowered : "other"
    }
}

/// M17 step 4.1c: the player's measurements over one playback, fed with instants so tests drive it. Stalls are counted
/// from `paused-for-cache` samples, but not before the first frame of a load (or a reload) and not inside a seek
/// (from its command to mpv's restart, or while mpv says `seeking`); a stall open when a seek starts ends there.
/// Seek waits run from the first seek command not yet restarted to the restart. The cache lead is sampled at most
/// every `cacheInterval`, under the same exclusions.
nonisolated struct PlexProbePlaybackMeter: Sendable {
    typealias Instant = ContinuousClock.Instant

    static let cacheInterval: Duration = .seconds(5)

    private(set) var playback = PlexProbeMeasures.Playback()
    private var firstFrameSeen = false
    private var stallSince: Instant?
    private(set) var seekSince: Instant?
    private var lastCacheSampleAt: Instant?

    var isInSeek: Bool { seekSince != nil }

    /// A reload (a renderer change) opens the file again: like a load, nothing counts until its first frame; an open
    /// seek is left unfinished.
    mutating func reloadStarted(at instant: Instant) {
        closeStall(at: instant)
        if seekSince != nil {
            seekSince = nil
            playback.seekWaits.unfinished += 1
        }
        firstFrameSeen = false
    }

    mutating func firstFrame(at instant: Instant) {
        firstFrameSeen = true
    }

    mutating func seekStarted(at instant: Instant) {
        guard seekSince == nil else { return }
        closeStall(at: instant)
        seekSince = instant
    }

    /// mpv's `playback-restart` that isn't a load's first frame.
    mutating func restarted(at instant: Instant) {
        guard let since = seekSince else { return }
        seekSince = nil
        let wait = Self.milliseconds(from: since, to: instant)
        playback.seekWaits.count += 1
        playback.seekWaits.longestMilliseconds = max(playback.seekWaits.longestMilliseconds, wait)
    }

    /// One reading of mpv's properties (nil: mpv didn't have it).
    mutating func sample(at instant: Instant, pausedForCache: Bool?, seeking: Bool?, cacheSeconds: Double?,
                         position: Double?) {
        if let position, position.isFinite { playback.lastPosition = position }
        guard firstFrameSeen, seekSince == nil, seeking != true else {
            closeStall(at: instant)
            return
        }
        if pausedForCache == true {
            if stallSince == nil { stallSince = instant }
        } else if pausedForCache == false {
            closeStall(at: instant)
        }
        if let cacheSeconds, cacheSeconds.isFinite,
           lastCacheSampleAt.map({ $0.duration(to: instant) >= Self.cacheInterval }) ?? true {
            lastCacheSampleAt = instant
            playback.cache.samples += 1
            playback.cache.minSeconds = min(playback.cache.minSeconds ?? cacheSeconds, cacheSeconds)
            playback.cache.lastSeconds = cacheSeconds
        }
    }

    /// The playback's measures as if it ended at `instant`: an open stall counted to then, an open seek unfinished.
    func finished(at instant: Instant) -> PlexProbeMeasures.Playback {
        var copy = self
        copy.closeStall(at: instant)
        if copy.seekSince != nil {
            copy.seekSince = nil
            copy.playback.seekWaits.unfinished += 1
        }
        return copy.playback
    }

    private mutating func closeStall(at instant: Instant) {
        guard let since = stallSince else { return }
        stallSince = nil
        let duration = Self.milliseconds(from: since, to: instant)
        playback.stalls.count += 1
        playback.stalls.totalMilliseconds += duration
        playback.stalls.longestMilliseconds = max(playback.stalls.longestMilliseconds, duration)
    }

    static func milliseconds(from start: Instant, to end: Instant) -> Int {
        let elapsed = start.duration(to: end)
        return max(0, Int(elapsed.components.seconds * 1000 + elapsed.components.attoseconds / 1_000_000_000_000_000))
    }
}

/// M17 step 4.1c: the probe's draws over a playback, with the seek windows left out of the longest gap. A window opens
/// at a seek command (or a reload) and closes at mpv's restart (or the reload's first frame); at its opening the period
/// is closed and the last draw forgotten, and every draw timed inside it (up to the closing take) adds its counts but
/// not its gap, so a seek's wait never shows as "longest gap".
nonisolated struct PlexProbeRenderLedger: Sendable {
    private(set) var totals = PlexProbeResults.RenderTotals()
    private(set) var inWindow = false

    /// A period's timings (the stats timer's take, which doesn't restart).
    mutating func add(_ timings: PlaybackStats.RenderTimings) {
        totals.add(timings, countingGap: !inWindow)
    }

    /// `take(restart)`: the layer's `takeRenderTimings`.
    mutating func openWindow(taking take: (Bool) -> PlaybackStats.RenderTimings) {
        guard !inWindow else { return }
        totals.add(take(true), countingGap: true)
        inWindow = true
    }

    mutating func closeWindow(taking take: (Bool) -> PlaybackStats.RenderTimings) {
        guard inWindow else { return }
        totals.add(take(true), countingGap: false)
        inWindow = false
    }
}

/// M17 step 4.1c (the reload fix): where a reload starts. While an earlier reload is still opening, mpv has no
/// `time-pos`; then the last known position, never 0.
nonisolated enum PlexProbeReloadPosition {
    static func position(current: Double?, lastKnown: Double?) -> Double? {
        if let current, current.isFinite { return current }
        return lastKnown
    }
}
#endif

#if MMTVL_DEV || DEBUG
/// M17 step 4.4: where a playback's sound went. The TV session's first two playbacks went to the mini's built-in
/// speakers as 2 ch (macOS's default output had moved) and the record couldn't show it. mpv's `audio-device` is
/// `auto` unless set (the probe never sets it), and with `auto` mpv's coreaudio output opens macOS's default output,
/// whose name and transport are read beside it. The device's name (a hardware name, e.g. a receiver's model) goes to
/// `results.jsonl` and the stats panel only; the log gets `logClass` and the channel count.
nonisolated struct PlexProbeAudioOutput: Codable, Equatable, Sendable {
    /// mpv's `audio-device` (`auto`, or `coreaudio/<device id>`).
    var mpvDevice: String?
    /// macOS's default output device's name, and its transport (`SystemPower.transportName`: "HDMI", "built-in", …).
    var systemDevice: String?
    var systemTransport: String?
    /// mpv's output channel count and layout (`audio-out-params/channel-count`, `…/hr-channels`).
    var channels: Int?
    var layout: String?

    init(properties: [String: String], systemDevice: String?, systemTransport: String?) {
        mpvDevice = properties["audio-device"]
        self.systemDevice = systemDevice
        self.systemTransport = systemTransport
        channels = properties["audio-out-params/channel-count"].flatMap { Int($0) }
        layout = properties["audio-out-params/hr-channels"]
    }

    /// Whether mpv plays to macOS's default output (`systemDevice` is the device used).
    var usesSystemDefault: Bool { mpvDevice == nil || mpvDevice == "auto" || mpvDevice == "" }

    /// For the log: `hdmi`, `built-in` or `other` (another transport, an unknown one, or a device mpv was given).
    var logClass: String {
        guard usesSystemDefault else { return "other" }
        switch systemTransport {
        case "HDMI": return "hdmi"
        case "built-in": return "built-in"
        default: return "other"
        }
    }

    /// "audio out hdmi 8 ch": a class word and a number only.
    var logText: String { "audio out \(logClass) \(channels.map(String.init) ?? "?") ch" }

    /// The stats panel's addition to its Audio out line: "Denon AVR (HDMI)", or mpv's own device when it isn't `auto`.
    var panelText: String? {
        guard usesSystemDefault else { return mpvDevice.map { "device \($0)" } }
        guard let systemDevice else { return nil }
        return systemTransport.map { "\(systemDevice) (\($0))" } ?? systemDevice
    }
}
#endif
