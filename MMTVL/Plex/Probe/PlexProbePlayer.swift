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
}

/// The probe's player as its model sees it (tests use a stub).
protocol PlexProbePlaying: AnyObject {
    var onEvent: ((PlexProbePlayerEvent) -> Void)? { get set }
    /// The view the probe screen hosts at window size; nil when the core couldn't be made.
    var videoView: MPVVideoView? { get }
    /// Loads a part URL (the server's own origin) with the token as this file's header (L15). `startPercent`:
    /// nil = from the start. Returns false when nothing was loaded (no core, or a token mpv can't be given).
    func play(url: URL, token: String, startPercent: Int?) -> Bool
    func stop()
    /// After `stop()`, when the probe closes (QA minor): drops the token and host kept for redaction. mpv lines that
    /// arrive afterwards are dropped, never logged, until the next `play`.
    func forgetSecrets()
}

/// M17 L14: the probe's own player, beside Live TV's pool (not `MPVPlayerController`): one `MPVHandle` with
/// `PlexProbeOptions.base`, made when the probe first plays and kept for the app's life (MPVHandle's wakeup callback
/// holds it unretained), and one `MPVVideoView` that never changes host. Holds the display-sleep assertion while a
/// file loads or plays. Every mpv line it logs passes `PlexProbeLog.redacted` with the token and the server's host.
final class PlexProbePlayer: PlexProbePlaying {
    var onEvent: ((PlexProbePlayerEvent) -> Void)?
    private(set) var videoView: MPVVideoView?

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
            videoView = view
            PlexProbeLog.logger.notice("Probe: mpv core created\(self.caFile == nil ? "" : " (another CA file)", privacy: .public)")
        } catch {
            coreFailed = true
            PlexProbeLog.logger.error("Probe: creating the mpv core failed: \(String(describing: error), privacy: .public)")
        }
    }

    func play(url: URL, token: String, startPercent: Int?) -> Bool {
        prepare()
        guard let mpv else { return false }
        guard let command = PlexProbeOptions.loadCommand(url: url, token: token, startPercent: startPercent) else {
            PlexProbeLog.logger.error("Probe: the token has characters mpv can't be given; nothing loaded")
            return false
        }
        secrets = [token] + [url.host()].compactMap { $0 }
        dropsLines = false
        if caFile != nil {
            // Security low 1: every load says so while the system's bundle isn't in use (never the path).
            PlexProbeLog.logger.notice("Probe: this load uses another CA file (-plexProbeCAFile), not the system's")
        }
        lastError = nil
        loadStartedAt = .now
        isLoading = true
        sleep.hold(true)
        mpv.command(command)
        return true
    }

    func stop() {
        isLoading = false
        loadStartedAt = nil
        mpv?.command(["stop"])
        sleep.hold(false)
    }

    func forgetSecrets() {
        secrets = []
        lastError = nil
        dropsLines = true
    }

    /// What a log line from mpv becomes in the probe's log: redacted, or nil (dropped) after `forgetSecrets()`.
    func loggedLine(_ text: String) -> String? {
        dropsLines ? nil : PlexProbeLog.redacted(text, secrets: secrets)
    }

    private func handle(_ event: MPVEvent) {
        switch event {
        case .fileLoaded:
            PlexProbeLog.logger.info("Probe: file loaded")
        case .playbackRestart:
            // The first one of a load is its first frame; later ones are seeks.
            guard isLoading, let start = loadStartedAt else { return }
            isLoading = false
            let elapsed = start.duration(to: .now)
            let milliseconds = Int(elapsed.components.seconds * 1000 + elapsed.components.attoseconds / 1_000_000_000_000_000)
            PlexProbeLog.logger.notice("Probe: playing after \(milliseconds) ms")
            onEvent?(.playing(milliseconds: milliseconds))
        case .endFile(let reason, let code):
            switch reason {
            case .stop, .redirect, .quit:
                // `stop`, or a new load replacing this one.
                return
            case .eof:
                isLoading = false
                sleep.hold(false)
                PlexProbeLog.logger.notice("Probe: playback ended")
                onEvent?(.ended)
            case .error, .other:
                isLoading = false
                sleep.hold(false)
                let text = lastError ?? String(cString: mpv_error_string(code))
                PlexProbeLog.logger.error("Probe: the load failed (\(code)): \(text, privacy: .public)")
                onEvent?(.failed(text))
            }
        case .shutdown:
            break
        case .log(let level, let text):
            guard let line = loggedLine(text) else { return }
            if level == "error" || level == "fatal" { lastError = line }
            PlexProbeLog.logger.notice("Probe mpv \(level, privacy: .public): \(line, privacy: .public)")
        }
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
