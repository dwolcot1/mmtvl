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

    /// Step 2.4: MMTVL quitting stops a transcode session before it exits: one request, waited for at most `timeout`
    /// (the completion runs on URLSession's queue, never main). Redirects refused, like every probe request. Returns
    /// false, sending nothing, for a URL that isn't https (security low: the token never travels unencrypted).
    @discardableResult
    static func sendBlocking(_ request: URLRequest, timeout: TimeInterval = 2) -> Bool {
        guard request.url?.scheme?.lowercased() == "https" else {
            PlexProbeLog.logger.error("Probe: a stop request that isn't https; not sent")
            return false
        }
        let session = URLSession(configuration: .ephemeral, delegate: RefusesRedirects(), delegateQueue: nil)
        let done = DispatchSemaphore(value: 0)
        let task = session.dataTask(with: request) { _, _, _ in done.signal() }
        task.resume()
        if done.wait(timeout: .now() + timeout) == .timedOut { task.cancel() }
        session.finishTasksAndInvalidate()
        return true
    }
}

/// What the probe screen does with a command.
enum PlexProbeOutcome: Equatable {
    case handled
    /// Back on the list: the router leaves the probe.
    case leave
}

/// M17 L11, L14, L17, L19, L20: the probe screen. Opening connects to the chosen server and scans the libraries
/// (`PlexProbeCatalog`), once per run; the list shows the classes on the left and their files on the right. Select
/// plays a file from the start, Play/Pause from 40 %: the decision request (GET), then the part through
/// `PlexProbePlaying` with the token as that file's header. During playback (step 2.3): Select shows the stats panel,
/// Left/Right seek ∓10 s, Rewind/Fast Forward ∓5 min, Menu opens the options (L20, the seek test, the speaker walk),
/// Channel Up/Down step the audio tracks, Play/Pause pauses. When the file ends or Back is pressed, the verdict sheet
/// shows (Back skips it); every playback leaves one record (`PlexProbeResults`). Home (the router) leaves at once
/// through `close()`, which also puts the display mode back. Logs rating keys, codes and counts, never titles, hosts
/// or tokens.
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

    /// What shows over the video.
    enum Overlay: Equatable {
        case none
        /// L19's facts, refreshed each second.
        case stats
        /// L20's options and the tests.
        case menu
        /// After playback: Good, or Problem with tags.
        case verdict
    }

    /// The menu's rows.
    enum MenuItem: Equatable {
        /// `options[index]`.
        case option(Int)
        case audioTrack, subtitleTrack, displayMode, seekTest, speakerWalk
        /// Step 2.4: a canned transcode request on the file playing.
        case transcode(PlexProbeTranscode.Request)
    }

    enum SeekTest: Equatable {
        case running(done: Int, total: Int)
        case finished(String)
    }

    /// The verdict sheet's rows.
    enum VerdictItem: Equatable {
        case good
        case tag(PlexProbeResults.Tag)
        case saveProblem
    }

    struct Environment {
        /// `PlexAccount.probeServer()`.
        var server: () async -> (url: URL, token: String)?
        var client: PlexAPI.ClientInfo
        var network: PlexNetwork
        /// Called once, when the probe first plays.
        var makePlayer: () -> any PlexProbePlaying
        /// Step 2.3: the display mode toggle (the app gives `PlexProbeDisplayModes.Live`; tests a stub).
        var displayModes: any PlexProbeDisplaySwitching = PlexProbeDisplayModes.Unavailable()
        /// Step 2.3: appends a record to `results.jsonl` (the app gives `PlexProbeResults.Store.live.append`).
        var saveRecord: (PlexProbeResults.Record) throws -> Void = { _ in }
        var now: () -> Date = { Date() }
        /// A seek of the seek test that hasn't restarted by then counts as timed out.
        var seekTimeout: Duration = .seconds(15)
        var statsInterval: Duration = .seconds(1)
        /// Step 2.4: sends a transcode session's stop and waits (MMTVL quitting; the app gives
        /// `PlexProbeNetwork.sendBlocking`). Other exits send it through `network` without waiting.
        var sendStopNow: (URLRequest) -> Void = { _ in }
        var sleep: (Duration) async -> Void = { try? await Task.sleep(for: $0) }
        var makeSessionID: () -> String = { PlexProbeTranscode.makeSessionID() }
        /// Step 3.1: the posters' GETs (the app gives `PlexProbeImages.liveFetch`), where they and `images.json` go
        /// (`PlexProbeImages.Storage.live`), and the canvas's points-to-pixels scale on the probe's screen.
        var posterFetch: PlexProbeImages.Fetch = { _, _ in throw URLError(.notConnectedToInternet) }
        var posterStorage = PlexProbeImages.Storage(
            folder: nil, resultsURL: FileManager.default.temporaryDirectory.appending(path: "probe-\(UUID().uuidString)")
                .appending(path: PlexProbeImages.resultsFileName))
        var pixelScale: () -> Double = { 2 }
        /// Step 3.2: the grids' frame meter, memory reading and `grids.jsonl` (the app appends to
        /// `PlexProbeGridRecord.defaultURL`).
        var grid = PlexProbeGridModel.Environment()
        /// Step 4.1a: writes the last decision check's table (the app gives `PlexProbeDecisionCheck.save` to
        /// `probe/decision-check.json`).
        var saveDecisionCheck: (PlexProbeDecisionCheck.Report) throws -> Void = { _ in }
        /// Step 4.1c: how often a transcode row reads the server's transcode sessions (one GET each).
        var serverPollInterval: Duration = .seconds(5)
        /// Step 4.4: macOS's default output device's name and transport (the app gives
        /// `SystemPower.defaultOutputDevice`); read with each stats reading.
        var audioOutputDevice: () -> (name: String, transport: String)? = { nil }
    }

    /// Step 3.1: the list's Menu (the probe's tools).
    enum Tool: Equatable {
        /// Step 3.1: every poster of the largest movie library, fetched and decoded (`PlexProbeImages`).
        case posters
        /// Step 3.2: a grid contender over step 3.1's posters.
        case grid(PlexProbeGridKind)
        /// Step 4.1a: every decision variant on the focused file, shown as a table.
        case decisionCheck
    }

    /// Step 2.4: a transcode session the server may be running, until its stop is sent.
    struct TranscodeSession {
        var id: String
        var server: URL
        var token: String
        /// Step 4.1a: the decision variant the session was asked with; its later requests (playlists, stop) take its
        /// headers too.
        var variant = PlexProbeDecisionVariant.baseline
    }

    static let startPercentForPlayPause = 40
    /// Rows of each list column shown at once when it's longer than the screen holds (the window follows the focus;
    /// Channel Up/Down page by it). Step 4.4: was 12, which ran off the TV's canvas (`PlexProbeLayout`).
    static let visibleRows = PlexProbeLayout.listCapacity - 1
    /// Left/Right and Rewind/Fast Forward, in seconds.
    static let shortSeek = 10.0
    static let longSeek = 300.0
    /// The seek test's 20 targets: fixed, alternating near and far jumps.
    static let seekTestFractions: [Double] = [0.05, 0.50, 0.10, 0.90, 0.25, 0.75, 0.15, 0.60, 0.35, 0.85,
                                              0.02, 0.45, 0.95, 0.20, 0.70, 0.30, 0.80, 0.40, 0.65, 0.55]
    static let messageDuration: Duration = .seconds(4)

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

    // Step 2.3.
    private(set) var overlay: Overlay = .none
    /// mpv's last report while a file plays.
    private(set) var snapshot: PlexProbeSnapshot?
    /// Step 4.4: where the sound goes, from the last stats reading.
    private(set) var audioOutput: PlexProbeAudioOutput?
    private(set) var isPaused = false
    /// L20's toggles; kept for the app's life, like the mpv options they set.
    private(set) var options = PlexProbeOptionsMenu.initial()
    private(set) var menuIndex = 0
    private(set) var audioTrackText: String?
    private(set) var subtitleTrackText: String?
    /// The display modes offered (read when the menu opens), the one in force, and the one Left/Right picked.
    private(set) var displayChoices: [PlexProbeDisplayModes.Mode] = []
    private(set) var displayCurrent: PlexProbeDisplayModes.Mode?
    private(set) var displayPick = 0
    private(set) var seekTest: SeekTest?
    /// A short line over the video (a track change, the speaker walk); cleared after `messageDuration`.
    private(set) var message: String?
    private(set) var verdictIndex = 0
    private(set) var verdictTags: Set<PlexProbeResults.Tag> = []

    // Step 3.1.
    /// The list's Menu is open.
    private(set) var toolsOpen = false
    private(set) var toolIndex = 0
    /// The poster run's last progress, while it runs.
    private(set) var posterProgress: PlexProbeImages.Progress?
    /// Step 3.2: the grid open over the list.
    private(set) var grid: PlexProbeGridModel?

    // Step 4.1a.
    /// The decision variant in force for this app run: the check's winner (step 4.1b: the first that can transcode),
    /// else the first the server accepted, else the baseline. Never persisted.
    private(set) var decisionVariant = PlexProbeDecisionVariant.baseline
    /// Step 4.1b: the check found a variant whose decision can transcode (`decisionVariant` is it).
    private(set) var decisionCanTranscode = false
    /// The automatic check has run this app run (a 401 or a cancelled check doesn't count).
    private(set) var decisionChecked = false
    /// The tools menu's Decision Check: its table while shown (Back closes it).
    private(set) var decisionCheckRows: [PlexProbeDecisionCheck.Row]?
    /// Step 4.4: the table's focused row (Up/Down move it, so a table longer than the screen scrolls).
    private(set) var decisionCheckIndex = 0
    @ObservationIgnored private(set) var decisionCheckTask: Task<Void, Never>?

    // Step 4.1c.
    /// The server's view of the transcode playing (polled every `serverPollInterval`); nil for direct playbacks.
    private(set) var serverView: PlexProbeMeasures.ServerView?
    /// The transcode's media playlist's shape when it was first fetched.
    private(set) var playlistShape: PlexProbeMeasures.PlaylistShape?
    @ObservationIgnored private(set) var serverPollTask: Task<Void, Never>?
    @ObservationIgnored private var serverFailuresInARow = 0
    /// After this many failed polls in a row the polling stops for the playback (no retry storm).
    static let maxServerFailuresInARow = 6

    @ObservationIgnored private let environment: Environment
    @ObservationIgnored private var server: (url: URL, token: String)?
    @ObservationIgnored private(set) var loadTask: Task<Void, Never>?
    @ObservationIgnored private(set) var playTask: Task<Void, Never>?
    /// Bumped on every play and stop, so a late answer or event for an earlier file is dropped.
    @ObservationIgnored private var playGeneration = 0
    /// Step 2.3: the playback's record, until it is saved (exactly once per playback).
    @ObservationIgnored private(set) var record: PlexProbeResults.Record?
    @ObservationIgnored private var playStartedAt: Date?
    @ObservationIgnored private var reachedPlaying = false
    @ObservationIgnored private var statsTask: Task<Void, Never>?
    @ObservationIgnored private(set) var seekTestTask: Task<Void, Never>?
    @ObservationIgnored private var pendingSeek: (token: Int, continuation: CheckedContinuation<Int?, Never>)?
    @ObservationIgnored private var seekToken = 0
    @ObservationIgnored private var messageTask: Task<Void, Never>?
    /// Step 2.4: the session of the transcode check playing (or starting); its stop is sent on every exit.
    @ObservationIgnored private(set) var transcodeSession: TranscodeSession?
    /// Set while `close(blocking: true)` runs (MMTVL quitting): the stop is sent and waited for.
    @ObservationIgnored private var stopsBlocking = false
    /// QA Q1: the session whose `start.m3u8` is in flight (asked, not answered).
    @ObservationIgnored private(set) var startInFlight: TranscodeSession?
    /// Step 3.1: the poster run; Back (or leaving) cancels it.
    @ObservationIgnored private(set) var posterTask: Task<Void, Never>?
    @ObservationIgnored private var posterGeneration = 0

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

    var menuItems: [MenuItem] {
        options.indices.map(MenuItem.option) + [.audioTrack, .subtitleTrack, .displayMode, .seekTest, .speakerWalk]
            + PlexProbeTranscode.Request.allCases.map(MenuItem.transcode)
    }

    var tools: [Tool] { [.posters] + PlexProbeGridKind.allCases.map(Tool.grid) + [.decisionCheck] }

    var isRunningDecisionCheck: Bool { decisionCheckTask != nil }

    var isRunningPosters: Bool { posterTask != nil }

    var verdictItems: [VerdictItem] {
        [.good] + PlexProbeResults.Tag.allCases.map(VerdictItem.tag) + [.saveProblem]
    }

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

    /// Home, Back from the list, MMTVL quitting: stops playback and any scan, saves the playback's record (no
    /// verdict), stops a transcode session (step 2.4; `blocking`: MMTVL quitting, waits for the stop), and puts the
    /// display mode back. The report is kept for the next open.
    func close(blocking: Bool = false) {
        stopsBlocking = blocking
        defer { stopsBlocking = false }
        // QA Q1: quitting while `start.m3u8` is in flight: the first stop may reach the server before the start does,
        // and the cancelled task's own stop would go out unwaited in an exiting process. So the stop is sent (and
        // waited for) once more after the first; each is bounded (`PlexProbeNetwork.sendBlocking`, 2 s).
        let quitDuringStart = blocking ? startInFlight : nil
        if playback != .none {
            finish("home")
        }
        if overlay == .verdict || record != nil {
            saveRecord(verdict: nil)
        }
        endPlayback()
        if let quitDuringStart { sendStop(quitDuringStart, again: true) }
        if posterTask != nil { cancelPosters(notice: false) }
        decisionCheckTask?.cancel()
        decisionCheckTask = nil
        decisionCheckRows = nil
        closeGrid()
        toolsOpen = false
        environment.displayModes.restore()
        displayCurrent = nil
        displayChoices = []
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
        if overlay == .verdict {
            handleVerdict(command)
            return .handled
        }
        if playback != .none {
            handlePlayback(command)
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
        if let grid {
            // Step 3.2: the grid has the keys; Back (no script running) closes it.
            if grid.handle(command) == .leave { closeGrid() }
            return .handled
        }
        if posterTask != nil {
            // Step 3.1: while the posters run, only Back, which stops them.
            if command == .back { cancelPosters(notice: true) }
            return .handled
        }
        if decisionCheckTask != nil {
            // Step 4.1a: while the Decision Check runs, only Back, which stops it.
            if command == .back {
                decisionCheckTask?.cancel()
                decisionCheckTask = nil
                decisionCheckRows = nil
                notice = "Decision Check stopped."
            }
            return .handled
        }
        if decisionCheckRows != nil {
            // Its table: Back (or Select, or Menu) closes it; Up/Down move through its rows (step 4.4).
            switch command {
            case .back, .select, .menu: decisionCheckRows = nil
            case .up: decisionCheckIndex = max(decisionCheckIndex - 1, 0)
            case .down: decisionCheckIndex = min(decisionCheckIndex + 1, max((decisionCheckRows?.count ?? 0) - 1, 0))
            default: break
            }
            return .handled
        }
        if toolsOpen {
            handleTools(command)
            return .handled
        }
        switch command {
        case .menu:
            toolsOpen = true
            toolIndex = 0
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

    // MARK: Tools (step 3.1)

    private func handleTools(_ command: RemoteCommand) {
        let items = tools
        switch command {
        case .up: toolIndex = max(toolIndex - 1, 0)
        case .down: toolIndex = min(toolIndex + 1, items.count - 1)
        case .select:
            switch items[toolIndex] {
            case .posters: startPosters()
            case .grid(let kind): openGrid(kind)
            case .decisionCheck: startDecisionCheck()
            }
        case .back, .menu: toolsOpen = false
        default: break
        }
    }

    /// Step 3.1: the whole poster measurement, off the main actor; progress comes back here.
    private func startPosters() {
        guard posterTask == nil, let server else { return }
        toolsOpen = false
        notice = nil
        posterGeneration += 1
        let generation = posterGeneration
        posterProgress = PlexProbeImages.Progress(stage: .listing, done: 0, total: 0)
        let network = environment.network
        let fetch = environment.posterFetch
        let storage = environment.posterStorage
        let client = environment.client
        let pixelScale = environment.pixelScale()
        PlexProbeLog.logger.notice("Probe posters: started (scale \(pixelScale, format: .fixed(precision: 3)))")
        posterTask = Task { [weak self] in
            let outcome: String
            do {
                let report = try await PlexProbeImages.run(
                    network: network, fetch: fetch, server: server.url, token: server.token, client: client,
                    pixelScale: pixelScale, storage: storage,
                    progress: { [weak self] progress in
                        Task { @MainActor [weak self] in
                            guard let self, posterTask != nil, generation == posterGeneration else { return }
                            posterProgress = progress
                        }
                    })
                outcome = PlexProbeImages.summaryText(report)
            } catch is CancellationError {
                return
            } catch let error as PlexProbeImages.RunError {
                outcome = error == .noMovieLibrary ? "Posters: the server has no movie library."
                    : "Posters: the largest movie library has no posters."
                PlexProbeLog.logger.error("Probe posters: \(String(describing: error), privacy: .public)")
            } catch let error as PlexProbeCatalog.ScanError {
                outcome = error == .unauthorized ? "Posters: Plex refused the sign-in."
                    : "Posters: the server answered \(Self.code(of: error))."
                PlexProbeLog.logger.error("Probe posters: the library failed: \(String(describing: error), privacy: .public)")
            } catch {
                outcome = "Posters: the run failed (see the log)."
                PlexProbeLog.logger.error("Probe posters: failed: \((error as NSError).domain, privacy: .public) \((error as NSError).code)")
            }
            guard let self, generation == posterGeneration else { return }
            posterTask = nil
            posterProgress = nil
            notice = outcome
        }
    }

    /// Step 3.2: a grid over step 3.1's grid-size posters (`posters.json`); none on disk: a notice says to run Posters.
    private func openGrid(_ kind: PlexProbeGridKind) {
        toolsOpen = false
        guard let folder = environment.posterStorage.folder, let manifest = PlexProbeImages.readManifest(folder: folder),
              !manifest.files.isEmpty else {
            notice = "No posters on disk: run Posters first."
            return
        }
        let posters = PlexProbePosterWindow(files: manifest.files, folder: folder,
                                            maxPixelSize: max(manifest.size.width, manifest.size.height))
        grid = PlexProbeGridModel(kind: kind, posters: posters, posterSize: manifest.size, environment: environment.grid)
        PlexProbeLog.logger.notice("Probe grid \(kind.rawValue, privacy: .public): opened, \(manifest.files.count) posters for \(posters.itemCount) items, \(manifest.ignoredFiles) bad names ignored")
    }

    private func closeGrid() {
        grid?.close()
        grid = nil
    }

    /// Back during the run, or leaving the probe: nothing is saved.
    private func cancelPosters(notice showsNotice: Bool) {
        posterTask?.cancel()
        posterTask = nil
        posterGeneration += 1
        posterProgress = nil
        PlexProbeLog.logger.notice("Probe posters: stopped")
        if showsNotice { notice = "Posters stopped; nothing saved." }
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

    private func handlePlayback(_ command: RemoteCommand) {
        guard playback == .playing else {
            // Starting or failed: only Back, which ends it.
            if command == .back { finish("back") }
            return
        }
        if overlay == .menu {
            handleMenu(command)
            return
        }
        switch command {
        case .select: overlay = overlay == .stats ? .none : .stats
        case .left: seek(by: -Self.shortSeek)
        case .right: seek(by: Self.shortSeek)
        case .rewind: seek(by: -Self.longSeek)
        case .fastForward: seek(by: Self.longSeek)
        case .menu: openMenu()
        case .channelUp: stepTrack(.audio, forward: true)
        case .channelDown: stepTrack(.audio, forward: false)
        case .playPause: togglePause()
        case .back: finish("back")
        default: break
        }
    }

    private func handleMenu(_ command: RemoteCommand) {
        if case .running = seekTest {
            // While the seek test runs, Back or Menu stops it; nothing else.
            if command == .back || command == .menu { cancelSeekTest() }
            return
        }
        let items = menuItems
        switch command {
        case .up: menuIndex = max(menuIndex - 1, 0)
        case .down: menuIndex = min(menuIndex + 1, items.count - 1)
        case .left: adjust(items[menuIndex], by: -1)
        case .right: adjust(items[menuIndex], by: 1)
        case .select: activate(items[menuIndex])
        case .playPause: togglePause()
        case .back, .menu: overlay = .none
        default: break
        }
    }

    private func handleVerdict(_ command: RemoteCommand) {
        let items = verdictItems
        switch command {
        case .up: verdictIndex = max(verdictIndex - 1, 0)
        case .down: verdictIndex = min(verdictIndex + 1, items.count - 1)
        case .select:
            switch items[verdictIndex] {
            case .good: saveRecord(verdict: .good)
            case .tag(let tag):
                if verdictTags.contains(tag) { verdictTags.remove(tag) } else { verdictTags.insert(tag) }
            case .saveProblem: saveRecord(verdict: .problem(verdictTags))
            }
        case .back:
            // Skips the verdict; the record is still saved.
            saveRecord(verdict: nil)
        default: break
        }
    }

    // MARK: Playback

    private func play(startPercent: Int?) {
        guard files.indices.contains(fileIndex), let server else { return }
        begin(files[fileIndex], server: server, mode: "direct", startPercent: startPercent)
    }

    /// Step 2.4: a canned transcode request on the file playing; its direct playback ends (saved without a verdict).
    private func playTranscode(_ request: PlexProbeTranscode.Request) {
        guard let entry = playingEntry, let server else { return }
        finish("transcode check")
        begin(entry, server: server, mode: request.rawValue, startPercent: nil)
    }

    /// `mode`: "direct", or a `PlexProbeTranscode.Request`'s raw value.
    private func begin(_ entry: PlexProbeCatalog.Entry, server: (url: URL, token: String), mode: String,
                       startPercent: Int?) {
        if record != nil { saveRecord(verdict: nil) }
        endPlayback()
        playGeneration += 1
        let generation = playGeneration
        playingEntry = entry
        decisionText = nil
        notice = nil
        playback = .starting
        reachedPlaying = false
        playStartedAt = environment.now()
        record = PlexProbeResults.Record(
            date: playStartedAt ?? Date(), ratingKey: entry.ratingKey, mediaIndex: entry.mediaIndex,
            title: entry.item.displayTitle, classes: classes(of: entry), file: PlexProbeResults.FileFacts(entry.media),
            mode: mode, startPercent: startPercent, options: optionsInForce)
        PlexProbeLog.logger.notice("""
            Probe: playing \(entry.ratingKey, privacy: .public) version \(entry.mediaIndex) \
            (\(entry.media.videoCodec ?? "?", privacy: .public)/\(entry.media.audioCodec ?? "?", privacy: .public)), \
            \(mode, privacy: .public)\(startPercent.map { " from \($0) %" } ?? "", privacy: .public)
            """)
        let transcode = PlexProbeTranscode.Request(rawValue: mode)
        playTask = Task { [weak self] in
            if let transcode {
                await self?.startTranscode(entry, transcode, server: server, generation: generation)
            } else {
                await self?.start(entry, server: server, startPercent: startPercent, generation: generation)
            }
        }
    }

    /// The classes the file was picked for (the record's `classes`).
    private func classes(of entry: PlexProbeCatalog.Entry) -> [String] {
        classes.filter { result in
            result.picks.contains { $0.ratingKey == entry.ratingKey && $0.mediaIndex == entry.mediaIndex }
        }.map(\.mediaClass.rawValue)
    }

    private func start(_ entry: PlexProbeCatalog.Entry, server: (url: URL, token: String), startPercent: Int?,
                       generation: Int) async {
        // Findings F: ask for a decision before the part (GET, L17). Its answer is shown and its codes logged; the
        // part is tried whatever it says, since the probe is about what mpv does with the file. Step 4.1a: the app
        // run's first decision runs the decision check first; every decision uses its winner.
        // Step 4.1b: the check asks transcode decisions, so the direct decision is always asked on its own after it.
        if !decisionChecked {
            let outcome: PlexProbeDecisionCheck.Outcome
            do {
                outcome = try await runDecisionCheck(entry, server: server, mode: .firstSuccess)
            } catch {
                return
            }
            guard generation == playGeneration else { return }
            if outcome.unauthorized {
                record?.decisionVariant = PlexProbeDecisionVariant.baseline.name
                record?.decisionStatus = 401
                fail("Plex refused the sign-in. Sign in again in Settings → Plex.", generation: generation)
                return
            }
        }
        var answer: (data: Data, code: Int)?
        let variant = decisionVariant
        if let request = PlexProbeAPI.decisionRequest(server: server.url, token: server.token, environment.client,
                                                      ratingKey: entry.ratingKey, mediaIndex: entry.mediaIndex,
                                                      partIndex: 0, variant: variant) {
            record?.decisionVariant = variant.name
            do {
                let (data, code) = try await environment.network.send(request)
                guard generation == playGeneration else { return }
                answer = (data, code)
            } catch {
                guard generation == playGeneration else { return }
                record?.decisionStatus = 0
                PlexProbeLog.logger.error("Probe: the decision request failed: \((error as NSError).domain, privacy: .public) \((error as NSError).code)")
            }
        }
        if let answer {
            if answer.code == 401 {
                record?.decisionStatus = 401
                fail("Plex refused the sign-in. Sign in again in Settings → Plex.", generation: generation)
                return
            }
            if PlexProbeDecisionCheck.isSuccess(answer.code), let decision = try? PlexProbeAPI.decodeDecision(answer.data) {
                decisionText = decision.generalDecisionText
                record?.decision = PlexProbeResults.DecisionFacts(decision)
                PlexProbeLog.logger.notice("""
                    Probe: decision \(decision.generalDecisionCode ?? -1) direct play \
                    \(decision.directPlayDecisionCode ?? -1) transcode \(decision.transcodeDecisionCode ?? -1) \
                    parts \(decision.partDecisions.joined(separator: ","), privacy: .public)
                    """)
            } else {
                if !PlexProbeDecisionCheck.isSuccess(answer.code) { record?.decisionStatus = answer.code }
                PlexProbeLog.logger.error("Probe: the decision request answered \(answer.code)")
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

    /// Step 4.1a: the decision check on `entry` (GETs of the direct decision only, no session; L17). Keeps the winner
    /// for the app run (none: the baseline) and writes `decision-check.json`. Throws only when cancelled.
    private func runDecisionCheck(_ entry: PlexProbeCatalog.Entry, server: (url: URL, token: String),
                                  mode: PlexProbeDecisionCheck.Mode) async throws -> PlexProbeDecisionCheck.Outcome {
        let network = environment.network
        let client = environment.client
        // Step 4.1b: the check asks the 1080p row's transcode decision (GETs only, no start.m3u8; L17). Fix round:
        // a fresh session id per variant (a server that caches a decision per session can't repeat the first row's
        // answer), and each id is stopped once its decision is done (L17: "stopped by the probe when its check
        // ends"), with the variant's own identity headers, best effort, on every path (`stopCheckSession`).
        let makeSessionID = environment.makeSessionID
        PlexProbeLog.logger.notice("Probe: decision check (\(mode.rawValue, privacy: .public)) on \(entry.ratingKey, privacy: .public)")
        let outcome = try await PlexProbeDecisionCheck.run(
            mode: mode, date: environment.now(),
            send: { variant in
                let session = makeSessionID()
                guard let request = PlexProbeTranscode.decisionRequest(
                    server: server.url, token: server.token, client, PlexProbeDecisionCheck.request,
                    ratingKey: entry.ratingKey, mediaIndex: entry.mediaIndex, container: entry.media.container,
                    session: session, variant: variant),
                      let stop = PlexProbeTranscode.stopRequest(server: server.url, token: server.token, client,
                                                                session: session, variant: variant)
                else { throw URLError(.badURL) }
                let answer: (Data, Int)
                do {
                    answer = try await network.send(request)
                } catch {
                    // No answer, or Back: the stop goes out without waiting.
                    await Self.stopCheckSession(stop, network: network, wait: false)
                    throw error
                }
                await Self.stopCheckSession(stop, network: network, wait: !Task.isCancelled)
                return answer
            },
            log: { PlexProbeLog.logger.notice("\($0, privacy: .public)") })
        // Step 4.1b (4.1a's open minor): Back while the last request returned keeps no winner and writes no file.
        try Task.checkCancellation()
        // QA Q2: a check where nothing answered (every row 0) isn't done: the next decision tries again.
        let answered = outcome.report.rows.contains { $0.status != 0 }
        if !outcome.unauthorized, answered {
            decisionChecked = true
            decisionVariant = outcome.winner ?? outcome.accepted ?? .baseline
            decisionCanTranscode = outcome.winner != nil
        }
        do {
            try environment.saveDecisionCheck(outcome.report)
        } catch {
            // Security low 4: the domain and code only (a file error's text can carry the home folder's path).
            PlexProbeLog.logger.error("Probe: saving the decision check failed: \((error as NSError).domain, privacy: .public) \((error as NSError).code)")
        }
        return outcome
    }

    /// Step 4.1b fix round: stops one decision check session, best effort: its status is ignored (404 is normal: the
    /// decision may have started nothing) and logged as a number only. `wait`: after an answered decision, so the
    /// check's next row follows the stop; else (no answer, or the check was cancelled) it is sent in its own task,
    /// which the cancellation doesn't reach, and Back isn't held up.
    nonisolated private static func stopCheckSession(_ request: URLRequest, network: PlexNetwork, wait: Bool) async {
        @Sendable func send() async {
            let code = (try? await network.send(request))?.1 ?? 0
            PlexProbeLog.logger.notice("Probe: decision check stop: \(code)")
        }
        if wait {
            await send()
        } else {
            Task.detached { await send() }
        }
    }

    /// Step 4.1a: the file the tools menu's Decision Check asks about: the focused file, else the first one listed.
    private var decisionCheckEntry: PlexProbeCatalog.Entry? {
        if files.indices.contains(fileIndex) { return files[fileIndex] }
        return classes.lazy.compactMap(\.picks.first).first
    }

    /// Step 4.1a: the tools menu's Decision Check: every variant, its table on screen, the winner kept.
    private func startDecisionCheck() {
        toolsOpen = false
        guard decisionCheckTask == nil, let server else { return }
        guard let entry = decisionCheckEntry else {
            notice = "Decision Check: no file to ask about."
            return
        }
        notice = nil
        decisionCheckRows = nil
        decisionCheckTask = Task { [weak self] in
            guard let self else { return }
            let outcome: PlexProbeDecisionCheck.Outcome
            do {
                outcome = try await runDecisionCheck(entry, server: server, mode: .all)
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            decisionCheckTask = nil
            decisionCheckRows = outcome.report.rows
            decisionCheckIndex = 0
            notice = outcome.unauthorized ? "Decision Check: Plex refused the sign-in."
                : outcome.winner.map { "Decision Check: \($0.name) can transcode; decisions use it. Saved to decision-check.json." }
                ?? "Decision Check: no variant can transcode; decisions use \((outcome.accepted ?? .baseline).name). Saved to decision-check.json."
        }
    }

    private func makePlayer() -> any PlexProbePlaying {
        let made = environment.makePlayer()
        made.onEvent = { [weak self] event in self?.playerEvent(event) }
        player = made
        return made
    }

    private func playerEvent(_ event: PlexProbePlayerEvent) {
        if case .seeked(let milliseconds) = event {
            if let pending = pendingSeek {
                resolveSeek(token: pending.token, milliseconds: milliseconds)
            } else if playback == .playing {
                record?.seekMilliseconds.append(milliseconds)
            }
            return
        }
        guard playback == .starting || playback == .playing else { return }
        switch event {
        case .playing(let milliseconds):
            // Again after a renderer change (the file is loaded again): the first one counts.
            if record?.firstFrameMilliseconds == nil { record?.firstFrameMilliseconds = milliseconds }
            // Step 4.1a: the render context exists by now, and mpv has said which renderer it uses.
            if let drawn = player?.drawnRenderer { record?.renderer = drawn }
            playback = .playing
            if !reachedPlaying {
                reachedPlaying = true
                startStats()
            }
        case .ended:
            finish("eof")
        case .failed(let text):
            captureMeasures()
            record?.ended = "failed"
            record?.error = text
            stopTimers()
            stopTranscodeSession()
            overlay = .none
            playback = .failed(text)
        case .seeked:
            break
        }
    }

    private func fail(_ text: String, generation: Int) {
        guard generation == playGeneration else { return }
        stopServerPolls()
        record?.ended = "failed"
        record?.error = text
        playback = .failed(text)
    }

    /// Power-off (`AppRouter.stopPlaybackForPowerOff`): stops what plays, saves its record without a verdict, and
    /// goes back to the list.
    func stopPlayback() {
        if playback != .none { finish("stopped") }
        if overlay == .verdict || record != nil { saveRecord(verdict: nil) }
        endPlayback()
    }

    /// The playback ends: the verdict sheet for a file that showed a frame and ended or was left with Back (not one
    /// that failed); else the record is saved at once.
    private func finish(_ ended: String) {
        let asksVerdict = reachedPlaying && record?.ended == nil && (ended == "back" || ended == "eof")
        if record?.ended == nil { record?.ended = ended }
        if ended == "eof" { notice = "Playback ended." }
        PlexProbeLog.logger.notice("Probe: playback of \(self.record?.ratingKey ?? "?", privacy: .public) ended (\(self.record?.ended ?? ended, privacy: .public))")
        captureMeasures()
        endPlayback()
        if asksVerdict {
            verdictIndex = 0
            verdictTags = []
            overlay = .verdict
        } else {
            saveRecord(verdict: nil)
        }
    }

    /// Stops the player, the timers and a transcode session; the record stays (the verdict sheet may follow).
    private func endPlayback() {
        playGeneration += 1
        playTask?.cancel()
        playTask = nil
        stopTimers()
        stopTranscodeSession()
        if playback != .none { player?.stop() }
        playback = .none
        playingEntry = nil
        decisionText = nil
        if overlay != .verdict { overlay = .none }
        isPaused = false
        snapshot = nil
        audioOutput = nil
        serverView = nil
        playlistShape = nil
        seekTest = nil
        audioTrackText = nil
        subtitleTrackText = nil
        message = nil
        messageTask?.cancel()
        messageTask = nil
    }

    private func stopTimers() {
        statsTask?.cancel()
        statsTask = nil
        stopServerPolls()
        cancelSeekTest()
    }

    /// Writes the playback's record (once) and leaves the verdict sheet. Step 4.1a: a sheet left without an answer
    /// (Back, Home, power-off) is recorded as `skipped`, unlike a playback never asked (no verdict).
    private func saveRecord(verdict: PlexProbeResults.Verdict?) {
        let verdict = verdict ?? (overlay == .verdict ? .skipped : nil)
        if overlay == .verdict { overlay = .none }
        guard var record else { return }
        self.record = nil
        record.verdict = verdict
        record.options = optionsInForce
        // Step 4.1c: the fixed sentence when a transcode stalled below real time, and one numbers-only line.
        let isTranscode = record.mode != "direct"
        record.diagnosis = PlexProbeMeasures.diagnosis(isTranscode: isTranscode, playback: record.measures,
                                                       server: record.server)
        // Step 4.4: where the sound went, as a class word and a channel count only (never the device's name).
        if let output = record.audioOutput {
            PlexProbeLog.logger.notice("Probe: \(record.mode, privacy: .public) \(output.logText, privacy: .public)")
        }
        if isTranscode, record.server != nil || record.measures != nil {
            PlexProbeLog.logger.notice("\(PlexProbeMeasures.logLine(mode: record.mode, playback: record.measures, server: record.server, playlist: record.playlist), privacy: .public)")
        }
        let verdictText = verdict.map {
            switch $0.rating {
            case .good: "good"
            case .skipped: "skipped"
            case .problem: "problem (\($0.tags.map(\.rawValue).joined(separator: ",")))"
            }
        } ?? "none"
        do {
            try environment.saveRecord(record)
            notice = (record.ended == "eof" ? "Playback ended. Result saved to results.jsonl." : "Result saved to results.jsonl.")
                + (record.diagnosis.map { " " + $0 } ?? "")
            PlexProbeLog.logger.notice("Probe: result saved for \(record.ratingKey, privacy: .public) (\(record.ended ?? "?", privacy: .public), verdict \(verdictText, privacy: .public))")
        } catch {
            notice = "Couldn't save the result (see the log)."
            PlexProbeLog.logger.error("Probe: saving the result failed: \(String(describing: error), privacy: .public)")
        }
    }

    // MARK: Controls (step 2.3)

    private func seek(by seconds: Double) {
        player?.seek(by: seconds)
    }

    private func togglePause() {
        guard let player else { return }
        isPaused = player.togglePause()
    }

    private func stepTrack(_ kind: PlexProbeTrackKind, forward: Bool) {
        guard let player else { return }
        let text = player.cycleTrack(kind, forward: forward)
        if kind == .audio {
            audioTrackText = text
            show(message: "Audio Track: \(text)")
        } else {
            subtitleTrackText = text
            show(message: "Subtitles: \(text)")
        }
        noteChange(kind == .audio ? "aid" : "sid", text)
    }

    private func show(message text: String) {
        message = text
        messageTask?.cancel()
        let duration = Self.messageDuration
        messageTask = Task { [weak self] in
            try? await Task.sleep(for: duration)
            guard !Task.isCancelled else { return }
            self?.message = nil
        }
    }

    /// L20: each change is logged ("Probe: tone-mapping=hable") and recorded.
    private func noteChange(_ name: String, _ value: String) {
        PlexProbeLog.logger.notice("Probe: \(name, privacy: .public)=\(value, privacy: .public)")
        let seconds = playStartedAt.map { environment.now().timeIntervalSince($0) } ?? 0
        record?.optionChanges.append(PlexProbeResults.OptionChange(name: name, value: value, seconds: seconds))
    }

    /// The record's `options`: L20's toggles, the display mode and the tracks picked.
    private var optionsInForce: [String: String] {
        var values = PlexProbeOptionsMenu.inForce(options)
        if let displayCurrent { values["display"] = "\(displayCurrent.sizeText) \(displayCurrent.rateText)" }
        if let audioTrackText { values["aid"] = audioTrackText }
        if let subtitleTrackText { values["sid"] = subtitleTrackText }
        return values
    }

    private func openMenu() {
        overlay = .menu
        let (modes, current) = environment.displayModes.choices()
        displayChoices = modes
        displayCurrent = current
        displayPick = current.flatMap { modes.firstIndex(of: $0) } ?? 0
    }

    private func adjust(_ item: MenuItem, by delta: Int) {
        switch item {
        case .option(let index): changeOption(index, by: delta)
        case .audioTrack: stepTrack(.audio, forward: delta > 0)
        case .subtitleTrack: stepTrack(.subtitle, forward: delta > 0)
        case .displayMode:
            guard !displayChoices.isEmpty else { return }
            displayPick = (displayPick + delta + displayChoices.count) % displayChoices.count
        case .seekTest, .speakerWalk, .transcode: break
        }
    }

    private func activate(_ item: MenuItem) {
        switch item {
        case .option(let index): changeOption(index, by: 1)
        case .audioTrack: stepTrack(.audio, forward: true)
        case .subtitleTrack: stepTrack(.subtitle, forward: true)
        case .displayMode: switchDisplayMode()
        case .seekTest: startSeekTest()
        case .transcode(let request): playTranscode(request)
        case .speakerWalk:
            // Step 2.3: the walk needs mpv's lavfi input, which this build doesn't have (`PlexProbeSpeakerWalk`).
            PlexProbeLog.logger.notice("Probe: speaker walk skipped (no lavfi input in this mpv build)")
            show(message: PlexProbeSpeakerWalk.unavailableText)
        }
    }

    private func changeOption(_ index: Int, by delta: Int) {
        guard options.indices.contains(index), !options[index].values.isEmpty else { return }
        let count = options[index].values.count
        options[index].index = ((options[index].index + delta) % count + count) % count
        let option = options[index]
        if option.id == "renderer" {
            player?.setRenderer(option.value == "default" ? nil : option.value)
            noteChange(option.id, option.value)
            let adjusted = PlexProbeOptionsMenu.adjusted(options, renderer: option.value)
            options = adjusted.options
            if adjusted.curveReset {
                player?.apply(PlexProbeOptionsMenu.assignments(id: "tone-mapping", value: "auto"))
                noteChange("tone-mapping", "auto")
            }
        } else {
            player?.apply(PlexProbeOptionsMenu.assignments(id: option.id, value: option.value))
            noteChange(option.id, option.value)
        }
    }

    private func switchDisplayMode() {
        guard displayChoices.indices.contains(displayPick) else {
            show(message: "No display modes to choose from.")
            return
        }
        let mode = displayChoices[displayPick]
        guard mode != displayCurrent else { return }
        if environment.displayModes.switchTo(mode) {
            displayCurrent = mode
            noteChange("display", "\(mode.sizeText) \(mode.rateText)")
        } else {
            show(message: "macOS didn't switch the display mode.")
        }
    }

    // MARK: Transcode check (step 2.4)

    /// The decision (shown per stream), `start.m3u8`, then the session's media playlist, each playlist checked
    /// against the server's origin (`PlexProbeTranscode`) before mpv gets anything.
    private func startTranscode(_ entry: PlexProbeCatalog.Entry, _ request: PlexProbeTranscode.Request,
                                server: (url: URL, token: String), generation: Int) async {
        // QA Q3: a transcode row is reachable only while a direct playback plays, so its decision (the check) has
        // always been asked; but a check where nothing answered isn't done (Q2). Then the check runs here first (GETs
        // of the direct decision, no session yet).
        if !decisionChecked {
            do {
                _ = try await runDecisionCheck(entry, server: server, mode: .firstSuccess)
            } catch {
                return
            }
            guard generation == playGeneration else { return }
        }
        // Step 4.1a: the app run's decision variant (the check's winner, else the baseline), for the whole session.
        let variant = decisionVariant
        let session = TranscodeSession(id: environment.makeSessionID(), server: server.url, token: server.token,
                                       variant: variant)
        guard let decisionRequest = PlexProbeTranscode.decisionRequest(
                server: server.url, token: server.token, environment.client, request, ratingKey: entry.ratingKey,
                mediaIndex: entry.mediaIndex, container: entry.media.container, session: session.id, variant: variant),
              let startRequest = PlexProbeTranscode.startRequest(
                server: server.url, token: server.token, environment.client, request, ratingKey: entry.ratingKey,
                mediaIndex: entry.mediaIndex, container: entry.media.container, session: session.id, variant: variant)
        else {
            fail("This file can't be asked for a transcode.", generation: generation)
            return
        }
        // 1. The decision (no session yet).
        record?.decisionVariant = variant.name
        do {
            let (data, code) = try await environment.network.send(decisionRequest)
            guard generation == playGeneration else { return }
            if !PlexProbeDecisionCheck.isSuccess(code) { record?.decisionStatus = code }
            guard code != 401 else {
                fail("Plex refused the sign-in. Sign in again in Settings → Plex.", generation: generation)
                return
            }
            let decision = try? PlexProbeAPI.decodeDecision(data)
            if let decision {
                decisionText = PlexProbeTranscode.summary(decision)
                record?.decision = PlexProbeResults.DecisionFacts(decision)
                let streams = decision.streamDecisions.map { "\($0.streamType ?? 0):\($0.codec ?? "?"):\($0.decision ?? "?")" }
                PlexProbeLog.logger.notice("""
                    Probe: \(request.rawValue, privacy: .public) decision \(decision.generalDecisionCode ?? -1) direct \
                    play \(decision.directPlayDecisionCode ?? -1) transcode \(decision.transcodeDecisionCode ?? -1) \
                    parts \(decision.partDecisions.joined(separator: ","), privacy: .public) \
                    streams \(streams.joined(separator: ","), privacy: .public)
                    """)
            }
            guard (200..<300).contains(code) else {
                PlexProbeLog.logger.error("Probe: \(request.rawValue, privacy: .public) decision answered \(code)")
                fail("The server answered \(code) to the decision.", generation: generation)
                return
            }
            // Step 4.1b: a 2xx isn't enough; start.m3u8 only when the decision says a conversion is available (the
            // user's run got 200 with 2000/3000/4005 and start.m3u8 then answered 400). The server's text shows on
            // screen (`decisionText`); the record's error is this fixed sentence.
            guard let decision, PlexProbeDecisionCheck.canTranscode(decision) else {
                PlexProbeLog.logger.error("Probe: \(request.rawValue, privacy: .public) decision can't transcode; start.m3u8 not asked")
                fail(decisionCanTranscode
                     ? "The server can't convert this file for this request, so the transcode wasn't started."
                     : "No way of asking found a conversion (Decision Check), so the transcode wasn't started.",
                     generation: generation)
                return
            }
        } catch {
            guard generation == playGeneration else { return }
            record?.decisionStatus = 0
            PlexProbeLog.logger.error("Probe: the transcode decision failed: \((error as NSError).domain, privacy: .public) \((error as NSError).code)")
            fail("The decision request failed.", generation: generation)
            return
        }
        // 2. start.m3u8: from here the server may run a session, so its stop goes out on every exit.
        transcodeSession = session
        startInFlight = session
        let master: (data: Data, code: Int)
        do {
            master = try await environment.network.send(startRequest)
            if startInFlight?.id == session.id { startInFlight = nil }
        } catch {
            if startInFlight?.id == session.id { startInFlight = nil }
            // Cancelled or failed, it may still have started the session.
            if generation != playGeneration { sendStop(session) } else { stopTranscodeSession() }
            guard generation == playGeneration else { return }
            PlexProbeLog.logger.error("Probe: start.m3u8 failed: \((error as NSError).domain, privacy: .public) \((error as NSError).code)")
            fail("The transcode didn't start (no answer).", generation: generation)
            return
        }
        guard generation == playGeneration else {
            // Left while it started: the stop sent at the exit may have gone first.
            sendStop(session)
            return
        }
        guard (200..<300).contains(master.code) else {
            stopTranscodeSession()
            PlexProbeLog.logger.error("Probe: start.m3u8 answered \(master.code)")
            // Step 4.1b: what the answer was, never its text (security review M1's form).
            PlexProbeLog.logger.error("Probe: start.m3u8 body: \(PlexProbeDecisionCheck.bodySummary(master.data), privacy: .public)")
            fail("The server answered \(master.code) to start.m3u8.", generation: generation)
            return
        }
        guard let startURL = startRequest.url else { return }
        let mediaURL: URL
        do {
            mediaURL = try PlexProbeTranscode.mediaPlaylistURL(master: String(decoding: master.data, as: UTF8.self),
                                                               base: startURL, server: server.url)
        } catch {
            refusePlaylist(error, generation: generation)
            return
        }
        guard mediaURL != startURL else {
            // Loading start.m3u8 again would start a second session.
            stopTranscodeSession()
            fail("start.m3u8 answered a media playlist; not loaded.", generation: generation)
            return
        }
        // 3. The media playlist: it may need a moment.
        var lastCode = 0
        for attempt in 1...PlexProbeTranscode.playlistAttempts {
            do {
                let (data, code) = try await environment.network.send(
                    PlexProbeTranscode.playlistRequest(mediaURL, token: server.token, environment.client,
                                                       variant: session.variant))
                guard generation == playGeneration else { return }
                lastCode = code
                if (200..<300).contains(code) {
                    do {
                        let text = String(decoding: data, as: UTF8.self)
                        _ = try PlexProbeTranscode.checkedURIs(in: text, base: mediaURL, server: server.url)
                        // Step 4.1c: the playlist's shape, once (tags and counts only, never a URI).
                        let shape = PlexProbeMeasures.PlaylistShape.parse(text)
                        playlistShape = shape
                        record?.playlist = shape
                        PlexProbeLog.logger.notice("Probe: transcode playlist: \(shape.summary, privacy: .public)")
                        // 4. mpv loads the checked playlist; FFmpeg fetches the segments it names.
                        let player = player ?? makePlayer()
                        guard player.playStream(url: mediaURL, token: server.token, session: session.id) else {
                            stopTranscodeSession()
                            fail("mpv couldn't load the transcode (see the log).", generation: generation)
                            return
                        }
                        startServerPolls(session, generation: generation)
                        return
                    } catch PlexProbeTranscode.PlaylistError.otherOrigin {
                        refusePlaylist(PlexProbeTranscode.PlaylistError.otherOrigin, generation: generation)
                        return
                    } catch {
                        // Not a playlist yet: ask again.
                    }
                }
            } catch {
                guard generation == playGeneration else { return }
            }
            if attempt < PlexProbeTranscode.playlistAttempts { await environment.sleep(PlexProbeTranscode.playlistRetryDelay) }
            guard generation == playGeneration else { return }
        }
        stopTranscodeSession()
        PlexProbeLog.logger.error("Probe: the transcode playlist didn't come (last answer \(lastCode))")
        fail("The transcode's playlist didn't come (the server answered \(lastCode)).", generation: generation)
    }

    private func refusePlaylist(_ error: Error, generation: Int) {
        stopTranscodeSession()
        if error as? PlexProbeTranscode.PlaylistError == .otherOrigin {
            PlexProbeLog.logger.error("Probe: the transcode playlist names another origin; refused")
            fail("The server's playlist names another address; not played.", generation: generation)
        } else {
            PlexProbeLog.logger.error("Probe: the transcode answer isn't a usable playlist")
            fail("The server's answer isn't a usable playlist.", generation: generation)
        }
    }

    /// Sends the stop of the session in use, once (every exit: the end, Back, Home, a new file, a failure, quitting).
    private func stopTranscodeSession() {
        guard let session = transcodeSession else { return }
        transcodeSession = nil
        sendStop(session)
    }

    private func sendStop(_ session: TranscodeSession, again: Bool = false) {
        guard let request = PlexProbeTranscode.stopRequest(server: session.server, token: session.token,
                                                           environment.client, session: session.id,
                                                           variant: session.variant) else { return }
        PlexProbeLog.logger.notice("Probe: stopping the transcode session\(self.stopsBlocking ? " (quitting)" : "", privacy: .public)\(again ? " again: its start was still in flight" : "", privacy: .public)")
        if stopsBlocking {
            environment.sendStopNow(request)
            return
        }
        let network = environment.network
        Task {
            do {
                let (_, code) = try await network.send(request)
                PlexProbeLog.logger.notice("Probe: the transcode stop answered \(code)")
            } catch {
                PlexProbeLog.logger.error("Probe: the transcode stop failed: \((error as NSError).domain, privacy: .public) \((error as NSError).code)")
            }
        }
    }

    // MARK: Stats

    private func startStats() {
        statsTask?.cancel()
        let interval = environment.statsInterval
        let generation = playGeneration
        statsTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, generation == playGeneration else { return }
                await refreshStats()
                try? await Task.sleep(for: interval)
            }
        }
    }

    /// One reading of mpv's properties into the stats panel and the record. Tests call it directly.
    func refreshStats() async {
        guard let player, playback == .playing else { return }
        let generation = playGeneration
        let snapshot = await player.snapshot()
        guard generation == playGeneration, playback == .playing else { return }
        self.snapshot = snapshot
        record?.mpv = snapshot.properties
        let device = environment.audioOutputDevice()
        let output = PlexProbeAudioOutput(properties: snapshot.properties, systemDevice: device?.name,
                                          systemTransport: device?.transport)
        audioOutput = output
        record?.audioOutput = output
        record?.render = snapshot.render
        record?.measures = snapshot.measures
        if let drawn = snapshot.drawnRenderer { record?.renderer = drawn }
    }

    // MARK: Step 4.1c: measures and the server's view

    /// The player's measures into the record, for a playback that showed a frame.
    private func captureMeasures() {
        guard reachedPlaying, record != nil, let player else { return }
        record?.measures = player.measures
    }

    /// Every `serverPollInterval` while the transcode plays: one GET of the server's transcode sessions. Stops with the
    /// playback (`stopTimers`, `fail`), when the session is stopped, or after `maxServerFailuresInARow` failures.
    private func startServerPolls(_ session: TranscodeSession, generation: Int) {
        serverPollTask?.cancel()
        serverView = PlexProbeMeasures.ServerView()
        record?.server = serverView
        serverFailuresInARow = 0
        let interval = environment.serverPollInterval
        serverPollTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: interval)
                guard !Task.isCancelled, let self, generation == playGeneration,
                      transcodeSession?.id == session.id else { return }
                guard await pollServer(session, generation: generation) else { return }
            }
        }
    }

    private func stopServerPolls() {
        serverPollTask?.cancel()
        serverPollTask = nil
    }

    /// One poll; tests call it directly. Returns false when polling should stop.
    @discardableResult
    func pollServer(_ session: TranscodeSession, generation: Int) async -> Bool {
        guard let request = PlexProbeServerSessions.request(server: session.server, token: session.token,
                                                            environment.client, variant: session.variant) else {
            return false
        }
        var outcome: PlexProbeServerSessions.Outcome?
        var status = 0
        do {
            let (data, code) = try await environment.network.send(request)
            status = code
            if (200..<300).contains(code) { outcome = PlexProbeServerSessions.parse(data, session: session.id) }
        } catch {
            status = 0
        }
        guard !Task.isCancelled, generation == playGeneration, serverView != nil else { return false }
        switch outcome {
        case .found(let poll):
            serverFailuresInARow = 0
            serverView?.add(poll, position: player?.measures.lastPosition)
        case .absent:
            serverFailuresInARow = 0
            serverView?.absentPolls += 1
        case .unreadable, nil:
            serverFailuresInARow += 1
            serverView?.failedPolls += 1
            if serverFailuresInARow == 1 {
                PlexProbeLog.logger.error("Probe: transcode sessions poll failed (\(status)\(outcome == .unreadable ? ", unreadable" : "", privacy: .public))")
            }
        }
        record?.server = serverView
        if serverFailuresInARow >= Self.maxServerFailuresInARow {
            PlexProbeLog.logger.error("Probe: transcode sessions polling stopped after \(self.serverFailuresInARow) failures in a row")
            return false
        }
        return true
    }

    // MARK: Seek test

    private func startSeekTest() {
        guard seekTestTask == nil, let player, playback == .playing else { return }
        let fractions = Self.seekTestFractions
        let generation = playGeneration
        seekTest = .running(done: 0, total: fractions.count)
        record?.seekTest = []
        PlexProbeLog.logger.notice("Probe: seek test started (\(fractions.count) seeks)")
        seekTestTask = Task { [weak self] in
            for (index, fraction) in fractions.enumerated() {
                guard let self, !Task.isCancelled, generation == playGeneration else { return }
                let milliseconds = await timedSeek(fraction, player: player)
                guard !Task.isCancelled, generation == playGeneration else { return }
                record?.seekTest?.append(PlexProbeResults.SeekSample(fraction: fraction, milliseconds: milliseconds))
                seekTest = .running(done: index + 1, total: fractions.count)
            }
            guard let self, generation == playGeneration else { return }
            let summary = Self.seekSummary(record?.seekTest ?? [])
            seekTest = .finished(summary)
            seekTestTask = nil
            PlexProbeLog.logger.notice("Probe: \(summary, privacy: .public)")
        }
    }

    private func timedSeek(_ fraction: Double, player: any PlexProbePlaying) async -> Int? {
        seekToken += 1
        let token = seekToken
        let timeout = environment.seekTimeout
        return await withCheckedContinuation { continuation in
            pendingSeek = (token, continuation)
            Task { [weak self] in
                try? await Task.sleep(for: timeout)
                guard let self, pendingSeek?.token == token else { return }
                // QA Q3: timed out. Its restart, if it still comes, isn't this or the next seek's time.
                player.forgetSeek()
                resolveSeek(token: token, milliseconds: nil)
            }
            player.seek(toFraction: fraction)
        }
    }

    private func resolveSeek(token: Int, milliseconds: Int?) {
        guard let pending = pendingSeek, pending.token == token else { return }
        pendingSeek = nil
        pending.continuation.resume(returning: milliseconds)
    }

    /// Back or Menu during the test, a new file, the end: the test stops; its samples so far stay in the record.
    private func cancelSeekTest() {
        seekTestTask?.cancel()
        seekTestTask = nil
        if let pending = pendingSeek { resolveSeek(token: pending.token, milliseconds: nil) }
        if case .running(let done, _) = seekTest {
            seekTest = .finished("Seek test stopped after \(done) seeks. " + Self.seekSummary(record?.seekTest ?? []))
        }
    }

    /// "Seek test: 20 seeks · median 310 ms · slowest 1200 ms · 0 timed out". Numbers only.
    static func seekSummary(_ samples: [PlexProbeResults.SeekSample]) -> String {
        let times = samples.compactMap(\.milliseconds).sorted()
        let timedOut = samples.count - times.count
        guard !times.isEmpty else { return "Seek test: \(samples.count) seeks · \(timedOut) timed out" }
        let median = times.count % 2 == 1 ? times[times.count / 2] : (times[times.count / 2 - 1] + times[times.count / 2]) / 2
        return "Seek test: \(samples.count) seeks · median \(median) ms · slowest \(times.last ?? 0) ms · \(timedOut) timed out"
    }
}
#endif
