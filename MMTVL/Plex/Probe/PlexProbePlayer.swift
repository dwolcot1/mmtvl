#if MMTVL_DEV || DEBUG
import AppKit
import Libmpv

/// What the probe's player tells its model.
nonisolated enum PlexProbePlayerEvent: Equatable, Sendable {
    /// The first frame after a load (`playbackRestart`), with the time since the load.
    case playing(milliseconds: Int)
    case ended
    /// Redacted text for the screen and the log: mpv's last error line, else its error code's name.
    case failed(String)
    /// Step 2.3: the `playbackRestart` after a seek, with the time since the seek command.
    case seeked(milliseconds: Int)
}

/// Step 2.3 (QA Q3): when the last seek command went out, so the `playbackRestart` that follows is reported as that
/// seek's time. A seek the model gave up on (timed out) is forgotten, so a later unrelated restart isn't reported as a
/// seek. Pure, so tests can drive it with their own instants.
nonisolated struct PlexProbeSeekClock: Sendable {
    private(set) var startedAt: ContinuousClock.Instant?

    mutating func start(at instant: ContinuousClock.Instant = .now) { startedAt = instant }
    mutating func forget() { startedAt = nil }

    /// A restart: the milliseconds since the seek in flight (then none is), or nil when no seek is waiting.
    mutating func restarted(at instant: ContinuousClock.Instant = .now) -> Int? {
        guard let start = startedAt else { return nil }
        startedAt = nil
        let elapsed = start.duration(to: instant)
        return Int(elapsed.components.seconds * 1000 + elapsed.components.attoseconds / 1_000_000_000_000_000)
    }
}

/// Step 2.3: which track Channel Up/Down and the menu step through.
nonisolated enum PlexProbeTrackKind: Sendable { case audio, subtitle }

/// Step 2.3 (L19): what mpv reports, read once a second while a file plays (the stats panel) and kept for the record.
nonisolated struct PlexProbeSnapshot: Equatable, Sendable {
    /// By mpv property name; properties mpv doesn't have (now, or in this build) are left out.
    var properties: [String: String]
    /// The video layer's draws since the load.
    var render: PlexProbeResults.RenderTotals
    /// The render API's renderer asked for (`default`: the library's).
    var renderer: String
    /// Step 4.1a: the renderer that draws, as mpv said when it made the render context (`gpu` or `gpu-next`); nil
    /// until it has said.
    var drawnRenderer: String? = nil
    /// Step 4.1c: stalls, seek waits and the cache lead so far.
    var measures = PlexProbeMeasures.Playback()

    static let empty = PlexProbeSnapshot(properties: [:], render: PlexProbeResults.RenderTotals(), renderer: "default")

    /// L19: the decoder, the video and audio parameters in and out, the outputs, frame timing and the counters
    /// (`PlaybackStats`' set), the tracks in use and the options under test. Never a title, path or URL
    /// (`track-list`, `path`, `filename` and `media-title` aren't read).
    static let propertyNames = [
        "hwdec-current", "current-vo", "current-ao", "video-format", "video-codec", "audio-codec-name",
        "video-params/pixelformat", "video-params/hw-pixelformat", "video-params/w", "video-params/h",
        "video-params/colormatrix", "video-params/colorlevels", "video-params/primaries", "video-params/gamma",
        "video-params/sig-peak", "video-params/light", "video-params/max-luma", "video-params/max-cll",
        "video-params/max-fall",
        "video-out-params/pixelformat", "video-out-params/w", "video-out-params/h", "video-out-params/colormatrix",
        "video-out-params/colorlevels", "video-out-params/primaries", "video-out-params/gamma",
        "video-out-params/sig-peak",
        "audio-params/format", "audio-params/samplerate", "audio-params/channel-count", "audio-params/hr-channels",
        "audio-out-params/format", "audio-out-params/samplerate", "audio-out-params/channel-count",
        "audio-out-params/hr-channels", "audio-device",
        "aid", "sid", "current-tracks/audio/codec", "current-tracks/audio/demux-channel-count",
        "current-tracks/sub/codec",
        "container-fps", "estimated-vf-fps", "display-fps", "estimated-display-fps", "vsync-ratio", "vsync-jitter",
        "avsync", "frame-drop-count", "decoder-frame-drop-count", "vo-delayed-frame-count", "mistimed-frame-count",
        "time-pos", "duration", "pause", "demuxer-cache-duration",
        "hwdec", "tone-mapping", "hdr-compute-peak", "target-peak", "deband", "interpolation", "audio-channels",
        "audio-spdif", "video-sync", "display-fps-override",
    ]

    /// Off the main actor: a property read waits for mpv's core.
    static func read(_ mpv: MPVHandle) -> [String: String] {
        var properties: [String: String] = [:]
        for name in propertyNames {
            if let value = mpv.string(name) { properties[name] = value }
        }
        return properties
    }

    func double(_ name: String) -> Double? { properties[name].flatMap(Double.init) }
}

/// Step 4.1c: one reading of the stall meter's properties, with the instant it was taken.
nonisolated struct PlexProbeMeterReading: Sendable {
    var at: ContinuousClock.Instant
    var pausedForCache: Bool?
    var seeking: Bool?
    var cacheSeconds: Double?
    var position: Double?

    /// Off the main actor: a property read waits for mpv's core.
    static func read(_ mpv: MPVHandle) -> PlexProbeMeterReading {
        func flag(_ name: String) -> Bool? { mpv.string(name).map { $0 == "yes" } }
        return PlexProbeMeterReading(at: .now, pausedForCache: flag("paused-for-cache"), seeking: flag("seeking"),
                                     cacheSeconds: mpv.double("demuxer-cache-duration"), position: mpv.double("time-pos"))
    }
}

/// The probe's player as its model sees it (tests use a stub).
protocol PlexProbePlaying: AnyObject {
    var onEvent: ((PlexProbePlayerEvent) -> Void)? { get set }
    /// The view the probe screen hosts at window size; nil when the core couldn't be made.
    var videoView: MPVVideoView? { get }
    /// Loads a part URL (the server's own origin) with the token as this file's header (L15). `startPercent`:
    /// nil = from the start. Returns false when nothing was loaded (no core, or a token mpv can't be given).
    func play(url: URL, token: String, startPercent: Int?) -> Bool
    /// Step 2.4: a transcode session's media playlist (HLS, checked by `PlexProbeTranscode` first), loaded with
    /// `PlexProbeTranscode.loadCommand`. `session`: the transcode session's id, redacted from mpv's lines like the
    /// token. Returns false when nothing was loaded.
    func playStream(url: URL, token: String, session: String) -> Bool
    func stop()
    /// After `stop()`, when the probe closes (QA minor): drops the token and host kept for redaction. mpv lines that
    /// arrive afterwards are dropped, never logged, until the next `play`.
    func forgetSecrets()

    // Step 2.3: the controls during playback.
    /// Returns whether mpv is paused now.
    func togglePause() -> Bool
    /// Relative, in seconds; `.seeked` follows when mpv restarts.
    func seek(by seconds: Double)
    /// To a fraction (0…1) of the file; `.seeked` follows when mpv restarts.
    func seek(toFraction fraction: Double)
    /// QA Q3: the model gave up on the seek in flight (timed out): a restart that comes later isn't reported.
    func forgetSeek()
    /// Sets mpv options at run time (L20's toggles; mpv keeps them for later files).
    func apply(_ assignments: [(name: String, value: String)])
    /// L20's renderer toggle: a new render context, then the file again from where it was. nil = the library's.
    func setRenderer(_ renderer: String?)
    /// The next or previous track of a kind; returns what's in use now ("2 · truehd", or "no").
    func cycleTrack(_ kind: PlexProbeTrackKind, forward: Bool) -> String
    /// mpv's properties (L19) and the draws since the load.
    func snapshot() async -> PlexProbeSnapshot
    /// Step 4.1a: the renderer that draws (`gpu` or `gpu-next`, from mpv's line when the render context was made); nil
    /// until mpv has said.
    var drawnRenderer: String? { get }
    /// Step 4.1c: the playback's measures up to now (an open stall counted to now); read when the record is saved.
    var measures: PlexProbeMeasures.Playback { get }
}

/// M17 L14: the probe's own player, beside Live TV's pool (not `MPVPlayerController`): one `MPVHandle` with
/// `PlexProbeOptions.base`, made when the probe first plays and kept for the app's life (MPVHandle's wakeup callback
/// holds it unretained), and one `MPVVideoView` that never changes host. Holds the display-sleep assertion while a
/// file loads or plays. Every mpv line it logs passes `PlexProbeLog.redacted` with the token and the server's host.
final class PlexProbePlayer: PlexProbePlaying {
    var onEvent: ((PlexProbePlayerEvent) -> Void)?
    private(set) var videoView: MPVVideoView?
    /// Step 4.1a: from mpv's "Using the … renderer." line (`PlexProbeRendererReport`), on each new render context.
    private(set) var drawnRenderer: String?

    private var mpv: MPVHandle?
    private var coreFailed = false
    private let sleep = SleepAssertion(name: "MMTVL Plex Probe", category: "PlexProbe")
    /// `[token, server host]` of the current load, for the redaction (L15). Kept after a stop (late lines still need
    /// it) until `forgetSecrets()`.
    private var secrets: [String] = []
    /// Set by `forgetSecrets()`, cleared by `play`: mpv lines are dropped meanwhile (nothing left to redact them with).
    private var dropsLines = false
    private var loadStartedAt: ContinuousClock.Instant?
    private var isLoading = false
    private var lastError: String?
    private var appliedDisplayRate: Double?
    /// Step 2.3: when the last seek command was sent (none: no seek waiting for its restart).
    private var seekClock = PlexProbeSeekClock()
    /// Step 2.3: the file in use again, from a position (a renderer change replaces the render context, which turns
    /// mpv's video off until the next load). Holds the token; nil after `stop()` and `forgetSecrets()`.
    private var reloadCommand: ((Double?) -> [String]?)?
    /// Step 2.3: the layer's draws since the load. Step 4.1c: with seek and reload windows left out of the gap.
    private var ledger = PlexProbeRenderLedger()
    /// Step 4.1c: stalls, seek waits, the cache lead and the last position, fed by `pollTask`.
    private var meter = PlexProbePlaybackMeter()
    /// Step 4.1c: reads `paused-for-cache`, `seeking`, `demuxer-cache-duration` and `time-pos` every `pollInterval`
    /// from a load until `stop()` or the file's end (MPVHandle has no property observation; polling keeps the shared
    /// player code unchanged). Stall times are therefore exact to about one interval.
    private var pollTask: Task<Void, Never>?
    private var pollGeneration = 0
    static let pollInterval: Duration = .milliseconds(200)
    /// Step 2.2's TLS check: `-plexProbeCAFile <path>` (Debug builds, launch arguments only, `PlexProbeLaunch`) points
    /// `tls-ca-file` at another bundle (e.g. an empty file, which must make the load fail). nil = `/etc/ssl/cert.pem`.
    let caFile: String?

    init(caFile: String? = PlexProbeLaunch.caFile()) {
        self.caFile = caFile.flatMap { $0.isEmpty ? nil : $0 }
    }

    /// Makes the core and the view once. A failure is logged and not retried.
    private func prepare() {
        guard mpv == nil, !coreFailed else { return }
        do {
            let mpv = try MPVHandle(options: PlexProbeOptions.base(caFile: caFile), logLevel: PlexProbeOptions.logLevel) {
                [weak self] event in
                Task { @MainActor in self?.handle(event) }
            }
            self.mpv = mpv
            let view = MPVVideoView(mpv: mpv)
            view.onDisplayRate = { [weak self] rate in self?.applyDisplayRate(rate) }
            view.videoLayer.onReady = { [weak self] replaced in
                Task { @MainActor in self?.renderContextReady(replaced: replaced) }
            }
            videoView = view
            PlexProbeLog.logger.notice("Probe: mpv core created\(self.caFile == nil ? "" : " (another CA file)", privacy: .public)")
        } catch {
            coreFailed = true
            PlexProbeLog.logger.error("Probe: creating the mpv core failed: \(String(describing: error), privacy: .public)")
        }
    }

    func play(url: URL, token: String, startPercent: Int?) -> Bool {
        prepare()
        guard mpv != nil else { return false }
        guard let command = PlexProbeOptions.loadCommand(url: url, token: token, startPercent: startPercent) else {
            PlexProbeLog.logger.error("Probe: the token has characters mpv can't be given; nothing loaded")
            return false
        }
        load(command, secrets: [token] + [url.host()].compactMap { $0 }) { seconds in
            PlexProbeOptions.loadCommand(url: url, token: token, startSeconds: seconds)
        }
        return true
    }

    func playStream(url: URL, token: String, session: String) -> Bool {
        prepare()
        guard mpv != nil else { return false }
        guard let command = PlexProbeTranscode.loadCommand(url: url, token: token) else {
            PlexProbeLog.logger.error("Probe: the transcode playlist can't be given to mpv; nothing loaded")
            return false
        }
        // `[token, host, session]` (`PlexProbeLog.redacted`'s order): the session id can stand in a segment's path.
        load(command, secrets: [token, url.host() ?? "", session]) { seconds in
            PlexProbeTranscode.loadCommand(url: url, token: token, startSeconds: seconds)
        }
        return true
    }

    /// Starts a load: the secrets for the redaction, the timers, the sleep assertion, unpaused.
    private func load(_ command: [String], secrets: [String], reload: @escaping (Double?) -> [String]?) {
        guard let mpv else { return }
        self.secrets = secrets
        dropsLines = false
        if caFile != nil {
            // Security low 1: every load says so while the system's bundle isn't in use (never the path).
            PlexProbeLog.logger.notice("Probe: this load uses another CA file (-plexProbeCAFile), not the system's")
        }
        lastError = nil
        loadStartedAt = .now
        isLoading = true
        seekClock.forget()
        reloadCommand = reload
        ledger = PlexProbeRenderLedger()
        meter = PlexProbePlaybackMeter()
        _ = videoView?.videoLayer.takeRenderTimings(restart: true)
        startPolling()
        sleep.hold(true)
        // mpv keeps `pause` across loads.
        mpv.setString("pause", "no")
        mpv.command(command)
    }

    func stop() {
        isLoading = false
        loadStartedAt = nil
        seekClock.forget()
        stopPolling()
        reloadCommand = nil
        mpv?.command(["stop"])
        sleep.hold(false)
    }

    func forgetSecrets() {
        secrets = []
        lastError = nil
        dropsLines = true
        reloadCommand = nil
    }

    // MARK: Controls (step 2.3)

    func togglePause() -> Bool {
        guard let mpv else { return false }
        mpv.command(["cycle", "pause"])
        return mpv.string("pause") == "yes"
    }

    func seek(by seconds: Double) {
        guard let mpv else { return }
        seekClock.start()
        openSeekWindow()
        mpv.command(["seek", String(format: "%.3f", seconds), "relative"])
    }

    func seek(toFraction fraction: Double) {
        guard let mpv else { return }
        seekClock.start()
        openSeekWindow()
        mpv.command(["seek", String(format: "%.3f", min(max(fraction, 0), 1) * 100), "absolute-percent"])
    }

    func forgetSeek() { seekClock.forget() }

    var measures: PlexProbeMeasures.Playback { meter.finished(at: .now) }

    /// Step 4.1c: a seek's wait isn't a draw gap; the stall meter leaves it out too.
    private func openSeekWindow() {
        if let layer = videoView?.videoLayer { ledger.openWindow(taking: layer.takeRenderTimings(restart:)) }
        meter.seekStarted(at: .now)
    }

    private func closeWindow() {
        if let layer = videoView?.videoLayer { ledger.closeWindow(taking: layer.takeRenderTimings(restart:)) }
    }

    private func startPolling() {
        pollTask?.cancel()
        pollGeneration += 1
        let generation = pollGeneration
        let interval = Self.pollInterval
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: interval)
                guard !Task.isCancelled, let self, generation == pollGeneration, let mpv else { return }
                let reading = await Task.detached { PlexProbeMeterReading.read(mpv) }.value
                guard !Task.isCancelled, generation == pollGeneration else { return }
                meter.sample(at: reading.at, pausedForCache: reading.pausedForCache, seeking: reading.seeking,
                             cacheSeconds: reading.cacheSeconds, position: reading.position)
            }
        }
    }

    private func stopPolling() {
        pollGeneration += 1
        pollTask?.cancel()
        pollTask = nil
    }

    func apply(_ assignments: [(name: String, value: String)]) {
        guard let mpv else { return }
        for assignment in assignments { mpv.setString(assignment.name, assignment.value) }
    }

    func setRenderer(_ renderer: String?) {
        guard let layer = videoView?.videoLayer else { return }
        layer.renderer = renderer
        layer.requestNewRenderContext()
    }

    func cycleTrack(_ kind: PlexProbeTrackKind, forward: Bool) -> String {
        guard let mpv else { return "no" }
        let property = kind == .audio ? "aid" : "sid"
        mpv.command(["cycle", property, forward ? "up" : "down"])
        let id = mpv.string(property) ?? "no"
        guard id != "no", let codec = mpv.string(kind == .audio ? "current-tracks/audio/codec" : "current-tracks/sub/codec")
        else { return id }
        return "\(id) · \(codec)"
    }

    func snapshot() async -> PlexProbeSnapshot {
        if let layer = videoView?.videoLayer { ledger.add(layer.takeRenderTimings(restart: false)) }
        let renderer = videoView?.videoLayer.renderer ?? "default"
        guard let mpv else {
            return PlexProbeSnapshot(properties: [:], render: ledger.totals, renderer: renderer,
                                     drawnRenderer: drawnRenderer, measures: measures)
        }
        let properties = await Task.detached { PlexProbeSnapshot.read(mpv) }.value
        return PlexProbeSnapshot(properties: properties, render: ledger.totals, renderer: renderer,
                                 drawnRenderer: drawnRenderer, measures: measures)
    }

    /// A render context was made. One that replaced another (a renderer change, or Core Animation's own) leaves mpv's
    /// video off until the next load, so a file in use is loaded again where it was (M7h 13g).
    private func renderContextReady(replaced: Bool) {
        guard replaced, let mpv, let reloadCommand else { return }
        // Step 4.1c: while an earlier reload still opens there's no `time-pos`: the last known one, not 0.
        let position = PlexProbeReloadPosition.position(current: mpv.double("time-pos"),
                                                        lastKnown: meter.playback.lastPosition)
        guard let command = reloadCommand(position) else { return }
        if let layer = videoView?.videoLayer { ledger.openWindow(taking: layer.takeRenderTimings(restart:)) }
        meter.reloadStarted(at: .now)
        PlexProbeLog.logger.notice("Probe: new render context (\(self.videoView?.videoLayer.renderer ?? "default", privacy: .public)); loading the file again where it was")
        loadStartedAt = .now
        isLoading = true
        seekClock.forget()
        sleep.hold(true)
        mpv.command(command)
    }

    /// What a log line from mpv becomes in the probe's log: redacted, or nil (dropped) after `forgetSecrets()`.
    func loggedLine(_ text: String) -> String? {
        dropsLines ? nil : PlexProbeLog.redacted(text, secrets: secrets)
    }

    /// mpv's events, on the main actor (internal for tests: the renderer line).
    func handle(_ event: MPVEvent) {
        switch event {
        case .fileLoaded:
            PlexProbeLog.logger.info("Probe: file loaded")
        case .playbackRestart:
            // The first one of a load is its first frame; later ones are seeks.
            if isLoading, let start = loadStartedAt {
                isLoading = false
                // Step 4.1c: a reload's window (if any) ends at its first frame; stalls count from here.
                closeWindow()
                meter.firstFrame(at: .now)
                let milliseconds = Self.milliseconds(since: start)
                PlexProbeLog.logger.notice("Probe: playing after \(milliseconds) ms")
                onEvent?(.playing(milliseconds: milliseconds))
            } else {
                // Step 4.1c: any restart ends the seek window (a timed-out seek's too, which `seekClock` forgot).
                closeWindow()
                meter.restarted(at: .now)
                if let milliseconds = seekClock.restarted() {
                    PlexProbeLog.logger.info("Probe: seek took \(milliseconds) ms")
                    onEvent?(.seeked(milliseconds: milliseconds))
                }
            }
        case .endFile(let reason, let code):
            switch reason {
            case .stop, .redirect, .quit:
                // `stop`, or a new load replacing this one.
                return
            case .eof:
                isLoading = false
                stopPolling()
                sleep.hold(false)
                PlexProbeLog.logger.notice("Probe: playback ended")
                onEvent?(.ended)
            case .error, .other:
                isLoading = false
                stopPolling()
                sleep.hold(false)
                let text = lastError ?? String(cString: mpv_error_string(code))
                PlexProbeLog.logger.error("Probe: the load failed (\(code)): \(text, privacy: .public)")
                onEvent?(.failed(text))
            }
        case .shutdown:
            break
        case .log(let level, let text):
            if let drawn = PlexProbeRendererReport.renderer(level: level, line: text) {
                // Step 4.1a: a constant line (no URL, title or token); it says which renderer the context uses.
                drawnRenderer = drawn
                PlexProbeLog.logger.notice("Probe: the render context uses \(drawn, privacy: .public) (asked: \(self.videoView?.videoLayer.renderer ?? "default", privacy: .public))")
                return
            }
            guard let line = loggedLine(text) else { return }
            if level == "error" || level == "fatal" { lastError = line }
            PlexProbeLog.logger.notice("Probe mpv \(level, privacy: .public): \(line, privacy: .public)")
        }
    }

    private static func milliseconds(since start: ContinuousClock.Instant) -> Int {
        let elapsed = start.duration(to: .now)
        return Int(elapsed.components.seconds * 1000 + elapsed.components.attoseconds / 1_000_000_000_000_000)
    }

    /// As `MPVPlayerController.applyDisplayRate` (M7n step 4a): `video-sync=display-resample` needs the screen's rate.
    private func applyDisplayRate(_ rate: Double?) {
        guard let mpv, rate != appliedDisplayRate else { return }
        appliedDisplayRate = rate
        mpv.setString("display-fps-override", DisplayRefresh.overrideValue(for: rate))
        PlexProbeLog.logger.notice("Probe: display rate \(rate.map { String(format: "%.2f Hz", $0) } ?? "unknown", privacy: .public)")
    }
}
#endif

#if MMTVL_DEV || DEBUG
/// M17 step 2.3: the speaker walk (a tone on one channel at a time) through mpv's `lavfi` input.
nonisolated enum PlexProbeSpeakerWalk {
    /// Whether this libmpv's FFmpeg opens `av://lavfi:` inputs. `PlexProbeSpeakerWalkTests` checks it with a real core.
    /// Step 2.3 (2026-12-05): no. This FFmpeg (n9.1, the probe's own build, as MPVKit's) leaves lavfi out of its
    /// inputs: mpv says "[lavf] Unknown lavf format lavfi", "Failed to recognize file format".
    static let isAvailable = false

    /// What the screen says instead.
    static let unavailableText = "Speaker walk skipped: this mpv build has no lavfi input."

    /// Step 4.4: the menu row's detail, so the row says why before it is chosen.
    static var rowDetail: String { isAvailable ? "" : "Not in this build: mpv has no lavfi input" }

    static func toneSource(frequency: Int, seconds: Int) -> String {
        "av://lavfi:sine=frequency=\(frequency):sample_rate=48000:duration=\(seconds)"
    }
}
#endif
