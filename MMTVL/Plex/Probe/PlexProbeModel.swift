#if MMTVL_DEV || DEBUG
import Foundation
import Observation

/// M17 step 2.2 (QA of step 2.1): the probe's requests all carry the token, so none follows a redirect. URLSession's
/// default handling would send the custom headers (`X-Plex-Token`) on to the redirect's host; with this delegate the
/// 3xx itself comes back as the answer (the catalog then throws `http(3xx)`).
nonisolated enum PlexProbeNetwork {
    nonisolated final class RefusesRedirects: NSObject, URLSessionTaskDelegate, Sendable {
        func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
            completionHandler(nil)
        }
    }

    /// Ephemeral, like `PlexNetwork.live`: no cookies or cache on disk; system trust.
    static func make(configuration: URLSessionConfiguration = .ephemeral) -> PlexNetwork {
        let session = URLSession(configuration: configuration, delegate: RefusesRedirects(), delegateQueue: nil)
        return PlexNetwork { request in
            let (data, response) = try await session.data(for: request)
            return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
        }
    }

    static let live = make()
}

/// What the probe screen does with a command.
enum PlexProbeOutcome: Equatable {
    case handled
    /// Back on the list: the router leaves the probe.
    case leave
}

/// M17 L11, L14, L17: the probe screen. Opening connects to the chosen server and scans the libraries
/// (`PlexProbeCatalog`), once per run; the list shows the classes on the left and their files on the right. Select
/// plays a file from the start, Play/Pause from 40 %: the decision request (GET), then the part through
/// `PlexProbePlaying` with the token as that file's header. Back goes from playback to the list, then leaves; Home
/// (the router) leaves at once through `close()`. Logs rating keys, codes and counts, never titles, hosts or tokens.
@Observable
final class PlexProbeModel {
    enum Phase: Equatable {
        case idle
        case connecting
        case scanning(PlexProbeCatalog.Progress)
        case ready
        case failed(String)
    }

    enum Playback: Equatable {
        case none
        /// The decision request, then the load, until the first frame.
        case starting
        case playing
        /// Shown over black until Back.
        case failed(String)
    }

    enum Column: Equatable { case classes, files }

    struct Environment {
        /// `PlexAccount.probeServer()`.
        var server: () async -> (url: URL, token: String)?
        var client: PlexAPI.ClientInfo
        var network: PlexNetwork
        /// Called once, when the probe first plays.
        var makePlayer: () -> any PlexProbePlaying
    }

    static let startPercentForPlayPause = 40
    /// Rows of each column shown at once (the window follows the focus).
    static let visibleRows = 12

    private(set) var phase: Phase = .idle
    private(set) var report: PlexProbeCatalog.Report?
    private(set) var column: Column = .classes
    private(set) var classIndex = 0
    private(set) var fileIndex = 0
    private(set) var playback: Playback = .none
    /// The file playing (or starting, or failed).
    private(set) var playingEntry: PlexProbeCatalog.Entry?
    /// The decision's `generalDecisionText` for the file playing; shown, never logged.
    private(set) var decisionText: String?
    /// A line under the title: how the last playback ended.
    private(set) var notice: String?
    /// The player, once made (the screen hosts its view).
    private(set) var player: (any PlexProbePlaying)?

    @ObservationIgnored private let environment: Environment
    @ObservationIgnored private var server: (url: URL, token: String)?
    @ObservationIgnored private(set) var loadTask: Task<Void, Never>?
    @ObservationIgnored private(set) var playTask: Task<Void, Never>?
    /// Bumped on every play and stop, so a late answer or event for an earlier file is dropped.
    @ObservationIgnored private var playGeneration = 0

    init(environment: Environment) {
        self.environment = environment
    }

    var isOpen: Bool { phase != .idle }

    /// L17 (still screens): video moves while a file starts or plays.
    var isShowingVideo: Bool { playback == .starting || playback == .playing }

    var classes: [PlexProbeCatalog.ClassResult] { report?.classes ?? [] }

    var focusedClass: PlexProbeCatalog.ClassResult? {
        classes.indices.contains(classIndex) ? classes[classIndex] : nil
    }

    var files: [PlexProbeCatalog.Entry] { focusedClass?.picks ?? [] }

    // MARK: Opening and closing

    /// Shows the list; connects and scans the first time (or after a failure).
    func open() {
        switch phase {
        case .ready, .connecting, .scanning:
            return
        case .idle, .failed:
            if report != nil, server != nil {
                phase = .ready
            } else {
                load()
            }
        }
    }

    /// Home: stops playback and any scan. The report and the server are kept for the next open.
    /// (Step 2.3's display mode is put back here too.)
    func close() {
        stopPlayback()
        loadTask?.cancel()
        loadTask = nil
        notice = nil
        phase = .idle
        // QA minor: the token isn't kept past the probe. The next open connects again (the catalog stays).
        server = nil
        player?.forgetSecrets()
    }

    /// Tests: whether the model holds the server's token now.
    var holdsToken: Bool { server != nil }

    private func load() {
        loadTask?.cancel()
        phase = .connecting
        loadTask = Task { [weak self] in
            guard let self else { return }
            guard let server = await environment.server() else {
                guard !Task.isCancelled else { return }
                PlexProbeLog.logger.error("Probe: no Plex server (not signed in, none chosen, or no answer)")
                phase = .failed("No Plex server. Sign in and choose a server in Settings → Plex, then press Select.")
                return
            }
            guard !Task.isCancelled else { return }
            self.server = server
            if report != nil {
                // Reopened after `close()`: the catalog from this run is kept.
                phase = .ready
                return
            }
            phase = .scanning(PlexProbeCatalog.Progress(phase: .listing, done: 0, total: 0))
            do {
                let report = try await PlexProbeCatalog.scan(
                    network: environment.network, server: server.url, token: server.token, client: environment.client,
                    progress: { progress in
                        Task { @MainActor [weak self] in
                            guard let self, case .scanning = phase else { return }
                            phase = .scanning(progress)
                        }
                    })
                guard !Task.isCancelled else { return }
                self.report = report
                classIndex = 0
                fileIndex = 0
                column = .classes
                phase = .ready
                PlexProbeLog.logger.notice("Probe: \(report.classes.count - report.noneClasses.count) of \(report.classes.count) classes have files")
            } catch is CancellationError {
                return
            } catch let error as PlexProbeCatalog.ScanError {
                guard !Task.isCancelled else { return }
                PlexProbeLog.logger.error("Probe: the scan failed: \(String(describing: error), privacy: .public)")
                phase = .failed(error == .unauthorized
                                ? "Plex refused the sign-in. Sign in again in Settings → Plex, then press Select."
                                : "The server answered \(Self.code(of: error)). Press Select to try again.")
            } catch {
                guard !Task.isCancelled else { return }
                PlexProbeLog.logger.error("Probe: the scan failed: \((error as NSError).domain, privacy: .public) \((error as NSError).code)")
                phase = .failed("The server didn't answer. Press Select to try again.")
            }
        }
    }

    private static func code(of error: PlexProbeCatalog.ScanError) -> String {
        switch error {
        case .unauthorized: "401"
        case .http(let code): "\(code)"
        }
    }

    // MARK: Commands

    func handle(_ command: RemoteCommand) -> PlexProbeOutcome {
        if playback != .none {
            // Step 2.3 adds the controls; for now only Back, which goes to the list.
            if command == .back { stopPlayback() }
            return .handled
        }
        guard phase == .ready else {
            switch command {
            case .back: return .leave
            case .select:
                if case .failed = phase { load() }
                return .handled
            default: return .handled
            }
        }
        switch command {
        case .up: move(by: -1)
        case .down: move(by: 1)
        case .channelUp: move(by: -Self.visibleRows)
        case .channelDown: move(by: Self.visibleRows)
        case .left: column = .classes
        case .right: if !files.isEmpty { column = .files }
        case .select:
            if column == .classes {
                if !files.isEmpty { column = .files }
            } else {
                play(startPercent: nil)
            }
        case .playPause:
            if column == .files { play(startPercent: Self.startPercentForPlayPause) }
        case .back:
            return .leave
        default:
            break
        }
        return .handled
    }

    private func move(by delta: Int) {
        switch column {
        case .classes:
            guard !classes.isEmpty else { return }
            let new = min(max(classIndex + delta, 0), classes.count - 1)
            if new != classIndex {
                classIndex = new
                fileIndex = 0
            }
        case .files:
            guard !files.isEmpty else { return }
            fileIndex = min(max(fileIndex + delta, 0), files.count - 1)
        }
    }

    // MARK: Playback

    private func play(startPercent: Int?) {
        guard files.indices.contains(fileIndex), let server else { return }
        let entry = files[fileIndex]
        stopPlayback()
        playGeneration += 1
        let generation = playGeneration
        playingEntry = entry
        decisionText = nil
        notice = nil
        playback = .starting
        PlexProbeLog.logger.notice("""
            Probe: playing \(entry.ratingKey, privacy: .public) version \(entry.mediaIndex) \
            (\(entry.media.videoCodec ?? "?", privacy: .public)/\(entry.media.audioCodec ?? "?", privacy: .public))\
            \(startPercent.map { " from \($0) %" } ?? "", privacy: .public)
            """)
        playTask = Task { [weak self] in
            await self?.start(entry, server: server, startPercent: startPercent, generation: generation)
        }
    }

    private func start(_ entry: PlexProbeCatalog.Entry, server: (url: URL, token: String), startPercent: Int?,
                       generation: Int) async {
        // Findings F: ask for a decision before the part (GET, L17). Its answer is shown and its codes logged; the
        // part is tried whatever it says, since the probe is about what mpv does with the file.
        if let request = PlexProbeAPI.decisionRequest(server: server.url, token: server.token, environment.client,
                                                      ratingKey: entry.ratingKey, mediaIndex: entry.mediaIndex,
                                                      partIndex: 0) {
            do {
                let (data, code) = try await environment.network.send(request)
                guard generation == playGeneration else { return }
                if code == 401 {
                    fail("Plex refused the sign-in. Sign in again in Settings → Plex.", generation: generation)
                    return
                }
                if (200..<300).contains(code), let decision = try? PlexProbeAPI.decodeDecision(data) {
                    decisionText = decision.generalDecisionText
                    PlexProbeLog.logger.notice("""
                        Probe: decision \(decision.generalDecisionCode ?? -1) direct play \
                        \(decision.directPlayDecisionCode ?? -1) transcode \(decision.transcodeDecisionCode ?? -1) \
                        parts \(decision.partDecisions.joined(separator: ","), privacy: .public)
                        """)
                } else {
                    PlexProbeLog.logger.error("Probe: the decision request answered \(code)")
                }
            } catch {
                guard generation == playGeneration else { return }
                PlexProbeLog.logger.error("Probe: the decision request failed: \((error as NSError).domain, privacy: .public) \((error as NSError).code)")
            }
        }
        guard generation == playGeneration, !Task.isCancelled else { return }
        guard let key = entry.partKey, let url = PlexProbeAPI.partURL(server: server.url, key: key) else {
            fail("This file has no part to play.", generation: generation)
            return
        }
        let player = player ?? makePlayer()
        guard player.play(url: url, token: server.token, startPercent: startPercent) else {
            fail("mpv couldn't load the file (see the log).", generation: generation)
            return
        }
    }

    private func makePlayer() -> any PlexProbePlaying {
        let made = environment.makePlayer()
        made.onEvent = { [weak self] event in self?.playerEvent(event) }
        player = made
        return made
    }

    private func playerEvent(_ event: PlexProbePlayerEvent) {
        guard playback == .starting || playback == .playing else { return }
        switch event {
        case .playing:
            playback = .playing
        case .ended:
            stopPlayback()
            notice = "Playback ended."
        case .failed(let text):
            playback = .failed(text)
        }
    }

    private func fail(_ text: String, generation: Int) {
        guard generation == playGeneration else { return }
        playback = .failed(text)
    }

    /// Back during playback, Home, a new file, Power-off (`AppRouter.stopPlaybackForPowerOff`): stops what plays and
    /// goes back to the list.
    func stopPlayback() {
        playGeneration += 1
        playTask?.cancel()
        playTask = nil
        if playback != .none { player?.stop() }
        playback = .none
        playingEntry = nil
        decisionText = nil
    }
}
#endif
